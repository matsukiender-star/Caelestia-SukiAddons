.pragma library

// Command-line agents other than Claude Code. Their JSON events are translated
// to Claude Code's stream-json, so claudecode.js handles the reply either way.

// Neither CLI can ask for permission without a terminal, and both run commands
// unasked by default (their plan modes only instruct the model). These rules
// are enforced by the CLI itself: read and search, nothing else.
var opencodeConfig = {
    permission: {
        "*": "deny",
        read: "allow",
        grep: "allow",
        glob: "allow",
        list: "allow",
        webfetch: "allow",
        websearch: "allow"
    }
};
var antigravitySettings = {
    permissions: { deny: ["command(*)", "write_file(*)", "mcp(*)", "execute_url(*)"] }
};

// Extends PATH: the session's often lacks the directories these CLIs
// install to. opencode waits for its input to end, so there is none.
var launcher = ["sh", "-c", "PATH=\"$HOME/.local/bin:$HOME/.opencode/bin:$PATH\"; exec \"$@\" </dev/null", "sh"];

// The output of a models command, one "id" or "id<tab>name" per line, as
// [{ id, label }]. "default" is the model the CLI is configured with.
function parseModels(text) {
    var models = [{ id: "default", label: "default" }];
    var lines = (text || "").split("\n");
    for (var i = 0; i < lines.length; i++) {
        var parts = lines[i].trim().split("\t");
        if (parts[0] === "default" && parts[1])
            models[0].label = "default (" + parts[1] + ")";
        else if (/^[^\s]+$/.test(parts[0]) && parts[0] !== "default")
            models.push({ id: parts[0], label: parts[1] || parts[0] });
    }
    return models;
}

function modelArgs(opts) {
    return opts.model && opts.model !== "default" ? ["--model", opts.model] : [];
}

function opencodeCommand(opts) {
    // A running opencode service would ignore the environment, hence --standalone.
    return launcher.concat(["env", "OPENCODE_CONFIG_CONTENT=" + JSON.stringify(opencodeConfig),
        "opencode", "run", "--standalone", "--format", "json"], modelArgs(opts),
        opts.sessionId ? ["--session", opts.sessionId] : [], ["--", opts.prompt]);
}

function antigravityCommand(opts) {
    return launcher.concat(["agy", "--disable-slash-commands", "--settings", JSON.stringify(antigravitySettings),
        "--output-format", "stream-json"], modelArgs(opts),
        opts.sessionId ? ["--conversation", opts.sessionId] : [], ["--print=" + opts.prompt]);
}

function createState() {
    return { started: Date.now(), step: -1, input: 0, cached: 0, output: 0, cost: 0, turns: 0 };
}

// Wraps a translator so that a line that is not a JSON object is no event at all.
function translator(from) {
    return function (st, line) {
        var evt;
        try {
            evt = JSON.parse(line);
        } catch (e) {
            return [];
        }
        return evt && typeof evt === "object" ? from(st, evt) : [];
    };
}

function messageStart() {
    return { type: "stream_event", event: { type: "message_start" } };
}

function textDelta(text) {
    return { type: "stream_event", event: { type: "content_block_delta", delta: { type: "text_delta", text: text } } };
}

function toolUse(id, name, input) {
    return { type: "assistant", message: { content: [{ type: "tool_use", id: id, name: name, input: input }] } };
}

function toolResult(id, content, isError) {
    return { type: "user", message: { content: [{ type: "tool_result", tool_use_id: id, content: content, is_error: isError }] } };
}

function errorResult(message) {
    return { type: "result", is_error: true, result: message || "Unknown error" };
}

function fromOpencode(st, evt) {
    var part = evt.part || {};
    var out = [{ type: "system", subtype: "init", session_id: evt.sessionID }];

    if (evt.type === "text") {
        out.push(messageStart(), textDelta(part.text || ""));
    } else if (evt.type === "tool_use") {
        var state = part.state || {};
        var input = state.input || {};
        var failed = state.status === "error";
        out.push(toolUse(part.id, part.tool, input.filePath ? { file_path: input.filePath } : input));
        out.push(toolResult(part.id, String((failed ? state.error : state.output) || ""), failed));
    } else if (evt.type === "step_finish") {
        var tokens = part.tokens || {};
        st.input += tokens.input || 0;
        st.cached += (tokens.cache || {}).read || 0;
        st.output += tokens.output || 0;
        st.cost += part.cost || 0;
        st.turns++;
        if (part.reason !== "tool-calls") {
            var result = {
                type: "result",
                num_turns: st.turns,
                usage: { input_tokens: st.input, cache_read_input_tokens: st.cached, output_tokens: st.output }
            };
            if (st.cost > 0)
                result.total_cost_usd = st.cost;
            out.push(result);
        }
    } else if (evt.type === "error") {
        var err = evt.error || {};
        out.push(errorResult(err.message || (err.data || {}).message || err.name));
    }
    return out;
}

function fromAntigravity(st, evt) {
    if (evt.event === "init")
        return [{ type: "system", subtype: "init", session_id: evt.conversation_id }];

    if (evt.event === "result") {
        var r = evt.result || {};
        // Its own totals are those of the whole conversation.
        var usage = r.usage || {};
        if (st.turns > 0)
            usage = { input_tokens: st.input, cache_read_tokens: st.cached, output_tokens: st.output };
        if (r.status !== "SUCCESS")
            return [errorResult(r.error ? (r.error.message || String(r.error)) : r.response || r.status)];
        return [{
            type: "result",
            result: r.response || "",
            duration_ms: Date.now() - st.started,
            num_turns: 1,
            usage: {
                input_tokens: usage.input_tokens,
                cache_read_input_tokens: usage.cache_read_tokens,
                output_tokens: usage.output_tokens
            }
        }];
    }

    var step = evt.step_update || {};
    var out = [];
    if (step.step_type === "agent_response" && step.state === "DONE" && step.usage) {
        st.input += step.usage.input_tokens || 0;
        st.cached += step.usage.cache_read_tokens || 0;
        st.output += step.usage.output_tokens || 0;
        st.turns++;
    }
    if (step.step_type === "agent_response" && step.text_delta) {
        if (step.step_index !== st.step)
            out.push(messageStart());
        st.step = step.step_index;
        out.push(textDelta(step.text_delta));
    } else if (step.step_type === "tool") {
        var info = step.tool_info || {};
        var params = info.parameters || {};
        var id = "step" + step.step_index;
        out.push(toolUse(id, step.tool_name, params.CommandLine ? { command: params.CommandLine } : params));
        if (step.state === "DONE" || step.state === "ERROR")
            out.push(toolResult(id, info.error ? info.error.message : String(info.output || ""), step.state === "ERROR"));
    }
    return out;
}

// What the shell's assistant asks of an agent; see modules/plugins/README.md there.
var opencode = {
    name: "opencode CLI",
    bin: "opencode",
    modelsCommand: launcher.concat(["opencode", "models"]),
    parseModels: parseModels,
    replyCommand: opencodeCommand,
    createState: createState,
    translate: translator(fromOpencode)
};

var antigravity = {
    name: "Antigravity CLI",
    bin: "agy",
    modelsCommand: launcher.concat(["sh", "-c",
        "sed -n 's/^ *\"model\": *\"\\(.*\\)\".*/default\\t\\1/p' \"$HOME/.gemini/antigravity-cli/settings.json\"; agy models"]),
    parseModels: parseModels,
    replyCommand: antigravityCommand,
    createState: createState,
    translate: translator(fromAntigravity)
};
