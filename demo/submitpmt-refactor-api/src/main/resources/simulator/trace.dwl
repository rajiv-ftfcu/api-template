%dw 2.0
output application/json
// Everything the app remembered about one request, in order
var entries = (payload default {}) pluck ((value, key) -> { key: key as String } ++ read(value as String, "application/json"))
var mine = entries filter ($.correlationId == vars.wanted) orderBy $.key
---
{
	correlationId: vars.wanted,
	calls: (mine filter ($.kind == "call")) map ((item, index) -> { order: index + 1, call: item.operation, reply: item.reply }),
	logs: (mine filter ($.kind == "log")) map ((item) -> item.entry)
}
