class_name CareText
extends RefCounted
## What a creature "says" when it turns care down: the results of
## CreatureState.feed / play / clean, as short text. "" when it worked.

const REFUSALS: Dictionary[StringName, String] = {
	&"full": "Not hungry",
	&"well": "Not sick",
	&"none": "None left",
	&"tired": "Too tired",
	&"again": "Not again yet",
	&"sick": "Feeling sick",
	&"clean": "Already clean",
	&"unknown": "?",
}


static func refusal(result: StringName) -> String:
	return REFUSALS.get(result, "")
