use std/assert
use ../navigation.nu [route guide]

assert equal (route {} "") "pager"
assert equal (route {agent: other} "") "pager"
assert equal (route {agent: codex, agent_status: working} "") [ctrl+x "["]
assert equal (route {agent: codex} "arrows/hjkl move · v mark text") "focused"
assert equal (route {agent: agy, agent_status: idle} "") [esc esc]
for state in [working unknown blocked] {
    assert equal (route {agent: agy, agent_status: $state} "") "agy"
}
for agent in [grok crush] {
    assert equal (route {agent: $agent, agent_status: idle} "") [tab]
}
assert equal (route {agent: crush} "tab focus editor") "focused"
assert equal (route {agent: crush} "enter confirm") "crush"
for agent in [kimi pi opencode] {
    assert equal (route {agent: $agent} "") $agent
}
for agent in [codex grok crush agy kimi pi opencode] {
    let mode = route {agent: $agent, agent_status: blocked} ""
    assert equal $mode $agent
    assert ((guide $mode | length) > 3)
}
