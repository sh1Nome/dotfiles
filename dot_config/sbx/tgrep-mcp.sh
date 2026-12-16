#!/bin/sh

CDPATH= cd -- "$1" || exit 1
results=$(mktemp -d) || exit 1
server_pid=

cleanup() {
    if [ -n "$server_pid" ]; then
        kill "$server_pid" 2>/dev/null || :
        wait "$server_pid" 2>/dev/null || :
    fi
    rm -rf -- "$results"
}

trap cleanup EXIT
trap 'exit 1' HUP INT TERM

server_running() {
    [ -f .tgrep/serve.json ] &&
        timeout 0.2 tgrep status . 2>/dev/null | grep -Fq 'Server status for '
}

search() {
    if ! server_running; then
        if [ -z "$server_pid" ] || ! kill -0 "$server_pid" 2>/dev/null; then
            tgrep serve . --exclude .git > "$results/server.log" 2>&1 &
            server_pid=$!
        fi
        remaining=50
        while ! server_running; do
            if [ "$remaining" -eq 0 ]; then
                printf '%s\n' 'Could not start the tgrep server.' >&2
                cat "$results/server.log" >&2
                return 2
            fi
            remaining=$((remaining - 1))
            sleep 0.1
        done
    fi

    # 先頭がハイフンの検索パターンをオプションとして解釈させない。
    MSYS2_ARG_CONV_EXCL='--regexp=' timeout 15 tgrep \
        --vimgrep --smart-case --hidden --color=never --regexp="$1" -- .
}

while IFS= read -r request; do
    status=-1
    : > "$results/out"
    : > "$results/err"
    if pattern=$(printf '%s\n' "$request" | jq -bej '
        select(type == "object" and has("id") and .method == "tools/call")
        | select(.params.name == "search_code") | .params.arguments.pattern
        | select(type == "string" and length > 0 and (contains("\u0000") | not))
        | . + "."
    ' 2>/dev/null); then
        status=0
        search "${pattern%.}" > "$results/out" 2> "$results/err" || status=$?
    fi

    printf '%s\n' "$request" | jq -Rc --argjson status "$status" \
        --rawfile output "$results/out" --rawfile error "$results/err" '
        def tool_result($text): {content: [{type: "text", text: $text}]};
        def error_result($text): tool_result($text) + {isError: true};
        def truncate:
            if length > 16000 then .[:16000] + "\n[Output truncated]" else . end;
        fromjson?
        | select(type == "object" and has("id"))
        | {jsonrpc: "2.0", id} + (
            if .method == "initialize" then
                .params.protocolVersion as $version
                | {result: {
                    protocolVersion: (
                        if ["2025-03-26", "2025-06-18", "2025-11-25"] | index($version)
                        then $version else "2025-11-25" end
                    ),
                    capabilities: {tools: {}},
                    serverInfo: {name: "tgrep", version: "1.0.0"}
                }}
            elif .method == "ping" then {result: {}}
            elif .method == "tools/list" then
                {result: {tools: [{
                    name: "search_code",
                    description: "Search project files for a regular expression.",
                    inputSchema: {
                        type: "object",
                        properties: {pattern: {type: "string", minLength: 1}},
                        required: ["pattern"]
                    },
                    annotations: {readOnlyHint: true}
                }]}}
            elif .method == "tools/call" then
                {result: (
                    if .params.name != "search_code" then error_result("Unknown tool.")
                    elif $status == -1 then error_result("pattern must be a non-empty string without NUL.")
                    elif $status == 124 then error_result("tgrep timed out after 15 seconds.")
                    elif $status > 1 then error_result($error | truncate)
                    elif $output == "" then tool_result("No matches.")
                    else tool_result($output | truncate)
                    end
                )}
            else {error: {code: -32601, message: "Method not found"}}
            end
        )
    '
done
