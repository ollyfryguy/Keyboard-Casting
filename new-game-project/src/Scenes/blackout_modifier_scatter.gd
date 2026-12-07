extends AbstractModifier

@onready var blackoutTimer : Timer = $BlackoutTimer
@onready var killTimer : Timer = $KillTimer

## Amount of characters to be censored per iteration of [member blackoutTimer]
@export var censorsPerIteration : int

var buffer : int = 3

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
	pass


func blackoutText() -> void:
	var characterIndices : PackedInt32Array = _getCharacterIndices()
	blackoutRequest.emit(characterIndices)

func _getCharacterIndices() -> PackedInt32Array:
	var validText : String = knownText.substr(buffer)
	var chosenIndices : PackedInt32Array = []
	for index in range(censorsPerIteration):
		chosenIndices.sort()
		var _charIndex : int = _getRandomIndexWithExclusion(0, validText.length(), chosenIndices)
		chosenIndices.append(_charIndex)

	return chosenIndices


## Requires a sorted excludeArray (set ascendingly)
func _getRandomIndexWithExclusion(startingIndex : int, endingIndex : int, excludeArray : PackedInt32Array) -> int:
	var _randomIndex : int = startingIndex + randi_range(0, endingIndex - startingIndex + 1 - excludeArray.size())
	for index in excludeArray:
		if _randomIndex < index:
			break
		_randomIndex += 1
	return _randomIndex

func _onBlackoutTimerTimeout() -> void:
	# clearBlackout()
	blackoutText()
	pass # Replace with function body.


func _onKillTimerTimeout() -> void:
	# clearBlackout()
	destroySelf()
	pass # Replace with function body.
