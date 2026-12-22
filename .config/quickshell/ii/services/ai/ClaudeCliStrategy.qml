import QtQuick
import qs.modules.common.functions as CF

/**
 * Talks to Claude through the locally installed Claude Code CLI, using its login (no API key).
 * Only web search is made available: no commands and no file access.
 */
ApiStrategy {
    property string requestModel: ""
    property string requestSystemPrompt: ""
    property string requestPrompt: ""
    property var requestTools: []

    function buildEndpoint(model: AiModel): string { return model.endpoint; }
    function buildAuthorizationHeader(apiKeyEnvVarName: string): string { return ""; }

    function buildRequestData(model: AiModel, messages, systemPrompt: string, temperature: real, tools: list<var>, filePath: string) {
        requestModel = model.model;
        requestSystemPrompt = systemPrompt;
        requestTools = Array.from(tools ?? []);
        if (messages.length === 1) {
            requestPrompt = messages[0].rawContent;
        } else {
            const history = messages.map(m => `<${m.role}>\n${m.rawContent}\n</${m.role}>`).join("\n\n");
            requestPrompt = `This is the conversation so far. Reply to the last user message only, without tags.\n\n${history}`;
        }
        return {};
    }

    // Replaces the curl request entirely
    function finalizeScriptContent(scriptContent: string): string {
        const quote = s => `'${CF.StringUtils.shellSingleQuoteEscape(s)}'`;
        const tools = quote(requestTools.join(","));
        return "#!/usr/bin/env bash\n"
            + "mkdir -p /tmp/quickshell/ai/claude && cd /tmp/quickshell/ai/claude || exit 1\n"
            + `printf '%s' ${quote(requestPrompt)} | claude -p --model ${quote(requestModel)}`
            + ` --tools ${tools}` + (requestTools.length > 0 ? ` --allowedTools ${tools}` : "")
            + ` --strict-mcp-config --setting-sources '' --disable-slash-commands --no-session-persistence`
            + ` --system-prompt ${quote(requestSystemPrompt)}`
            + ` --output-format stream-json --include-partial-messages --verbose 2>&1\n`;
    }

    function parseResponseLine(line, message) {
        let data;
        try {
            data = JSON.parse(line);
        } catch (e) { // Plain text means the CLI itself is complaining
            message.rawContent += line + "\n";
            message.content += line + "\n";
            return {};
        }

        if (data.type === "stream_event") {
            const delta = data.event?.delta;
            if (data.event?.type === "content_block_delta" && delta?.type === "text_delta") {
                message.rawContent += delta.text;
                message.content += delta.text;
            }
            return {};
        }

        if (data.type === "result") {
            if (data.is_error) {
                const errorMsg = `**Error**: ${data.result || data.subtype}`;
                message.rawContent += errorMsg;
                message.content += errorMsg;
            }
            const usage = data.usage ?? {};
            const input = (usage.input_tokens ?? 0) + (usage.cache_creation_input_tokens ?? 0) + (usage.cache_read_input_tokens ?? 0);
            const output = usage.output_tokens ?? 0;
            return { finished: true, tokenUsage: { input: input, output: output, total: input + output } };
        }
        return {};
    }
}
