// node test.js
const assert = require("assert");
const src = require("fs").readFileSync(__dirname + "/agents.js", "utf8").replace(/^\.pragma library$/m, "");
const { opencode, antigravity } = new Function(src + "\nreturn { opencode, antigravity };")();

function run(agent, events) {
    const st = agent.createState();
    const out = events.flatMap(e => agent.translate(st, JSON.stringify(e)));
    return { result: out.filter(e => e.type === "result").pop(), text: out.map(e => e.event?.delta?.text ?? "").join("") };
}
const has = (cmd, ...args) => cmd.join("\n").includes(args.join("\n"));

// Every run carries the rules that keep the agent read-only.
const oc = opencode.replyCommand({ prompt: "- hi", sessionId: "s1", model: "a/b" });
const rules = JSON.parse(oc.find(a => a.startsWith("OPENCODE_CONFIG_CONTENT=")).replace(/^[^=]*=/, "")).permission;
assert.strictEqual(rules["*"], "deny");
assert.ok(!["bash", "shell", "edit", "write", "task"].some(t => t in rules));
assert.ok(oc.includes("--standalone"), "a running opencode service would ignore the rules");
assert.ok(has(oc, "--model", "a/b", "--session", "s1", "--", "- hi"));

const agy = antigravity.replyCommand({ prompt: "- hi", sessionId: "c1", model: "default" });
const deny = JSON.parse(agy[agy.indexOf("--settings") + 1]).permissions.deny;
assert.ok(deny.includes("command(*)") && deny.includes("write_file(*)"));
assert.ok(!agy.includes("--model") && has(agy, "--conversation", "c1", "--print=- hi"));

// Events become Claude Code's.
const failed = run(opencode, [{ type: "error", sessionID: "s", error: { message: "Model unavailable" } }]);
assert.ok(failed.result.is_error && failed.result.result === "Model unavailable");
assert.deepStrictEqual(opencode.translate(opencode.createState(), "not json"), []);

// A resumed Antigravity conversation reports the totals of all its turns.
const usage = { input_tokens: 20, cache_read_tokens: 5, output_tokens: 3 };
const reply = run(antigravity, [
    { event: "init", conversation_id: "c1" },
    { event: "step_update", step_update: { step_type: "agent_response", state: "DONE", step_index: 6, text_delta: "ok", usage } },
    { event: "result", result: { status: "SUCCESS", response: "ok", duration_seconds: 2365, num_turns: 3, usage: { input_tokens: 900 } } }
]);
assert.strictEqual(reply.text, "ok");
assert.deepStrictEqual(reply.result.usage, { input_tokens: 20, cache_read_input_tokens: 5, output_tokens: 3 });
assert.ok(reply.result.duration_ms < 60000 && reply.result.num_turns === 1);

assert.deepStrictEqual(antigravity.parseModels("Fetching available models...\ndefault\tNeon (High)\nneon-low\tNeon (Low)\n"),
    [{ id: "default", label: "default (Neon (High))" }, { id: "neon-low", label: "Neon (Low)" }]);
console.log("ok");
