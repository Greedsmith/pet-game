extends TestSuite
## The Journal never holds keyboard focus by surprise: the name field exists
## only while renaming, and every button ignores the keyboard (M1 hands-on
## check: typing was caught by an always-open name field).

var _journal: JournalWindow


func before_each() -> void:
	super.before_each()
	_journal = JournalWindow.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(_journal)


func cleanup() -> void:
	super.cleanup()
	_journal.free()


func _card(id: String) -> Dictionary:
	return _journal._cards[id]


func test_no_text_field_until_rename() -> void:
	var id := TestUtil.hatch_starter()
	var card := _card(id)
	check(not (card["edit"] as Control).visible, "name field hidden")
	check((card["name"] as Control).visible, "name shown as text")
	check((card["rename"] as Control).visible, "Rename button shown")


func test_buttons_ignore_the_keyboard() -> void:
	TestUtil.hatch_starter()
	EggState.add_egg(&"western_dragon", Enums.Origin.FOUND)
	_journal._rebuild()
	var buttons := _journal.find_children("*", "Button", true, false)
	check(buttons.size() >= 7, "found the buttons (%d)" % buttons.size())
	for node: Node in buttons:
		check_eq((node as Button).focus_mode, Control.FOCUS_NONE, "%s ignores the keyboard" % (node as Button).text)


func test_rename_save_cancel_and_leaving() -> void:
	var id := TestUtil.hatch_starter()
	var card := _card(id)
	var edit: LineEdit = card["edit"]
	_journal._start_rename(id)
	check(edit.visible and (card["save"] as Control).visible, "field and Save shown")
	check(not (card["name"] as Control).visible, "plain name hidden meanwhile")
	edit.text = "Bramble"
	_journal._finish_rename(id, true)
	check_eq(CreatureState.get_creature(id).name, "Bramble", "Save renames")
	check(not edit.visible, "field gone after saving")
	check_eq((card["name"] as Label).text, "Bramble", "new name shown")
	_journal._start_rename(id)
	edit.text = "Oops"
	_journal._finish_rename(id, false)
	check_eq(CreatureState.get_creature(id).name, "Bramble", "Cancel keeps the old name")
	check(not edit.visible, "field gone after cancelling")
	_journal._start_rename(id)
	edit.text = "Cinder"
	_journal._close_renames()
	check_eq(CreatureState.get_creature(id).name, "Cinder", "switching away keeps what was typed")
	check(not edit.visible, "and closes the field")
	_journal._start_rename(id)
	edit.text = "   "
	_journal._finish_rename(id, true)
	check_eq(CreatureState.get_creature(id).name, "Cinder", "an empty name keeps the old one")
