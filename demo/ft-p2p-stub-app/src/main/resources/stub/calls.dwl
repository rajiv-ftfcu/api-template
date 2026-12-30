%dw 2.0
output application/json
---
((payload default {}) pluck ((value, key) -> { key: key as String, call: read(value as String, "application/json") }))
	filter ((item) -> vars.wanted == null or item.call.correlationId == vars.wanted)
	orderBy ((item) -> item.key)
	map ((item, index) -> { order: index + 1 } ++ item.call)
