extends AbstractModifier

@onready var blackoutTimer : Timer = $BlackoutTimer
@onready var killTimer : Timer = $KillTimer

## Amount of characters to be censored per iteration of [member blackoutTimer]
@export var censorsPerIteration : int = 5

## The minimum gap between valid random indices from [member getCharacterIndices()]. So with a buffer of 3, [0, 4] are valid chosen indices, but [0, 3] is not.
var buffer : int = 3

static var chosenIndices : PackedInt32Array

signal blackoutRequest(arrayofIndexes : PackedInt32Array)

## Matches with all BBCode tags.
static var bbcodeRegex : RegEx = RegEx.create_from_string(r"\[.*?\]")

## The amount of cycles of blackout timer to go through before self destruction
var killCounterMax : int = 6
var killCounter : int = 0


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	connectInitialization()
	super._ready()
	var _parentNode : Node = get_parent()
	if (_parentNode != null):
		blackoutRequest.connect(_parentNode.handleBlackoutRequest)
		blackoutTimer.start()
		killTimer.start()
	pass # Replace with function body.


func _process(_delta: float) -> void:
	super._process(_delta)

func connectInitialization() -> void:
	initialized.connect(blackoutText)
	pass


func blackoutText() -> void:
	var characterIndices : PackedInt32Array = _getCharacterIndices()
	blackoutRequest.emit(characterIndices)

func _getCharacterIndices() -> PackedInt32Array:
	var length : int = knownText.length()
	if length == 0:
		push_error("_getCharacterIndices called when knownText is empty.")
		return PackedInt32Array()

	var addedIndex : int
	var excludedIntervals : Array[Array] = _getBBCodeIntervals(knownText)

	for i in censorsPerIteration:
		addedIndex = _getRandomBufferedIndex(0, length-1, excludedIntervals, buffer)
		excludedIntervals.append([(addedIndex - buffer) + GlobalActiveList.UsedList.length(), (addedIndex + buffer) + GlobalActiveList.UsedList.length()])
		chosenIndices.append(addedIndex + GlobalActiveList.UsedList.length())
	
	chosenIndices.sort()
	return chosenIndices

	
## Requires a sorted excludeArray (set ascendingly)
func _getRandomIndexWithExclusion(startingIndex : int, endingIndex : int, excludeArray : PackedInt32Array) -> int:
	var _randomIndex : int = startingIndex + randi_range(0, endingIndex - startingIndex + 1 - excludeArray.size())
	for index in excludeArray:
		if _randomIndex < index:
			break
		_randomIndex += 1
	return _randomIndex

## Requires a sorted excludeArray (set ascendingly)
func _getRandomBufferedIndex(startingIndex: int, endingIndex: int, excludedIntervals: Array, bufferSize: int) -> int:
	# Filters and clamps interval to valid range.
	var active_intervals: Array = []
	for interval : Array in excludedIntervals:
		var s = max(startingIndex, interval[0])
		var e = min(endingIndex, interval[1])
		if s <= e:
			active_intervals.append([s, e])
	
	# If no exclusions exist, return a clean random index
	if active_intervals.is_empty():
		return randi_range(startingIndex, endingIndex)

	# Merge Overlapping Intervals
	active_intervals.sort_custom(func(a, b): return a[0] < b[0])
	
	var merged: Array = []
	var current_interval = active_intervals[0]
	
	for i in range(1, active_intervals.size()):
		var next_interval = active_intervals[i]
		# If intervals overlap or are adjacent, merge them
		if next_interval[0] <= current_interval[1] + 1:
			current_interval[1] = max(current_interval[1], next_interval[1])
		else:
			merged.append(current_interval)
			current_interval = next_interval
	merged.append(current_interval)


	var gaps: Array = []
	var last_pos = startingIndex - 1
	
	for interval in merged:
		if interval[0] > last_pos + 1:
			gaps.append([last_pos + 1, interval[0] - 1])
		last_pos = interval[1]
	
	# Check for a gap at the very end of the text
	if last_pos < endingIndex:
		gaps.append([last_pos + 1, endingIndex])

	# Weights gaps; larger gaps have a higher chance of selection
	if not gaps.is_empty():
		var total_width : int = 0
		for gap in gaps:
			total_width += (gap[1] - gap[0] + 1)
		
		var roll = randf() * total_width
		var current_sum : int = 0
		for gap in gaps:
			var width = (gap[1] - gap[0] + 1)
			current_sum += width
			if roll < current_sum:
				return randi_range(gap[0], gap[1])


	push_error("_getRandomBufferedIndex failed; no valid targets exist. Returning -1.")
	return -1


## BBCode is stored as an array of arrays, with each array containing a start and end value for that given BBCode tag.
func _getBBCodeIntervals(text: String) -> Array[Array]:
	var intervals : Array[Array]
	
	for match in bbcodeRegex.search_all(text):
		intervals.append([match.get_start(), match.get_end() - 1])
	
	return intervals


func _onBlackoutTimerTimeout() -> void:
	killCounter += 1
	if killCounter >= killCounterMax:
		chosenIndices.clear()
		TextDisplayScript.removeBlackoutBBCode()
		destroySelf()
	else:
		chosenIndices.clear()
		TextDisplayScript.removeBlackoutBBCode()
		blackoutText()
