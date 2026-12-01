extends AbstractModifier

var errorHash : String = "arbitrary error code".sha256_text()
@onready var blackoutTimer : Timer = $BlackoutTimer
@onready var killTimer : Timer = $KillTimer

signal blackoutRequest(arrayofIndexes : PackedInt32Array)


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	connectInitialization()
	super._ready()
	var _parentNode : Node = get_parent()
	if (_parentNode != null):
		blackoutRequest.connect(_parentNode.handleBlackoutRequest)
	pass # Replace with function body.


func connectInitialization() -> void:
	initialized.connect(blackoutText)

func blackoutText() -> void:
	var validWord : String = _findValidWord()
	if validWord == errorHash:
		destroySelf()
	else:
		var startingIndex : int = GlobalActiveList.KnownText.find(validWord)
		var arrayofIndexes : PackedInt32Array
		for index in range(validWord.length()):
			arrayofIndexes.append(startingIndex + index)
		blackoutRequest.emit(arrayofIndexes)
		
	pass

func _findValidWord() -> String:
	var attemptIndex : int = 0
	while attemptIndex >= 0 and attemptIndex < 10:
		randomize()
		var dictionary : Dictionary = randomWordMap(_textToWordArray(knownText))
		var word : String = dictionary.keys().get(0)
		if TextDictionary.words.find(word) != -1:
			return str(word)
		else:
			attemptIndex += 1
	push_warning("No valid word found for blackout modifier, aborting.")
	return errorHash