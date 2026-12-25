extends MarginContainer
class_name TextDisplayScript

@export var textLabel : RichTextLabel

var textFinished : bool = false

var tempFlag : bool = false

## KnownText, modified to contain viewable portions (like BBCode)
static var displayText : String
static var displayUsedText : String
static var displayActiveText : String

## Key name is the index of the cached change, with the GREATEST value being the most recent change.
static var changesCache : Dictionary[PackedInt32Array, String] = {}


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var _resX : float = get_viewport().get_visible_rect().size.x
	var _padding : float = get_theme_constant("margin_left") + get_theme_constant("margin_right")
	textLabel.custom_maximum_size = Vector2((_resX - _padding), -1.0)
	
	GlobalActiveList.finishedLastWordQueried.connect(LastWordFinished)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:

	displayText = GlobalActiveList.KnownText
	applyCachedChanges(displayText, false)
	var sharedLength := 0
	while sharedLength < displayText.length() and sharedLength < GlobalActiveList.PlayerText.length() and displayText.substr(sharedLength, 1) == GlobalActiveList.PlayerText.substr(sharedLength, 1):
		sharedLength += 1
	displayUsedText = displayText.substr(0, sharedLength)

	if displayText.begins_with(GlobalActiveList.PlayerText):
		displayActiveText = displayText.substr(GlobalActiveList.PlayerText.length())
		
	if displayUsedText + displayActiveText != displayText:
		displayActiveText = displayActiveText.substr(1)



	# Clear cache if reset occurs (KnownText completely changed, e.g., empty)
	if displayText == "":
		if changesCache.size() > 0:
			changesCache.clear()


	if textFinished == false:
		textLabel.text = grayOutText(displayUsedText) + displayActiveText
		# print("Display Text", displayText)
		tempFlag = false
	elif textFinished == true:
		textLabel.text = redOutText(displayText)

static func escapeBBCode(text: String) -> String:
	text = text.replace("[", "[lb]")
	text = text.replace("]", "[rb]")
	return text


## Only desired for BBCode additions / visual only additions
static func cacheChange(knownTextIndices : PackedInt32Array, typeOfChange : String) -> void:
	match typeOfChange:
		"BlackoutModifier":
			if changesCache.has(knownTextIndices) != true:
				changesCache.set(knownTextIndices, typeOfChange)
				print("Changes Cached")
				print(changesCache)
			else:
				push_warning("Attempted to cache an exact replica of dictionary key; cache aborted")
		_: push_error("Attempted to cache a change of invalid type.")
	pass


static func applyCachedChanges(textToAlter : String, isDestructive : bool) -> void:
	var sortedKeys : Array[PackedInt32Array] = changesCache.keys().duplicate(true)
	sortedKeys.sort()
	sortedKeys.reverse()
	for key in sortedKeys:
		var value : String = changesCache.get(key)
		match value:
			"BlackoutModifier":
				colorBackgroundTextArray(key, "black")
			_: push_error("Attempted to apply a cached change with invalid value")
		if isDestructive:
			changesCache.erase(key)
		pass

func grayOutText(text : String) -> String:
	text = escapeBBCode(text)
	return "[color=gray]%s[/color]" % text
	

func redOutText(text : String) -> String:
	text = escapeBBCode(text)
	return "[color=red]%s[/color]" % text

## Valid colors are currently: Gray, Red
func colorText(text : String, color : String) -> String:
	color = color.to_lower()
	if color == "gray" or color == "grey":
		text = grayOutText(text)
	elif color == "red":
		text = redOutText(text)
	return text


static func colorBackgroundText(text : String, color : String) -> String:
	color = color.to_lower()
	text = escapeBBCode(text)
	if color == "black":
		return "[bgcolor=black]%s[/bgcolor]" % text
	push_warning("Color Background Text used without valid color chosen; returning unmodified text")
	return text


static func colorBackgroundTextArray(textArrayIndices : PackedInt32Array, color : String) -> void:
	var _DisplayTextArrayCopy : PackedStringArray = displayText.split()

	color = color.to_lower()

	for index in textArrayIndices:
		var _char : String = _DisplayTextArrayCopy.get(index)
		_char = escapeBBCode(_char)
		var _modifiedChar : String
	
		# If at starting index of consecutive indices
		if textArrayIndices.find(index + 1) != -1 and textArrayIndices.find(index - 1) == -1:
			_modifiedChar = "[bgcolor=%s]%s" % [color, _char]
		
		# If at index in the middle of consecutive indices
		elif textArrayIndices.find(index + 1) != -1 and textArrayIndices.find(index - 1) != -1:
			_modifiedChar = _char
		
		# If at index at the end of consecutive indices
		elif textArrayIndices.find(index + 1) == -1 and textArrayIndices.find(index - 1) != -1:
			_modifiedChar = "%s[/bgcolor]" % _char
		
		# If at lone index
		elif textArrayIndices.find(index + 1) == -1 and textArrayIndices.find(index - 1) == -1:
			_modifiedChar = colorBackgroundText(_char, color)

		_DisplayTextArrayCopy.set(index, _modifiedChar)
	var displayTextString : String = "".join(_DisplayTextArrayCopy)
	displayText = displayTextString

	# Verification Check
	pass


static func removeBBCodeFromDisplay() -> void:
	var _DisplayTextArrayCopy : PackedStringArray = displayText.split()
	var _displayTextCopy : String = displayText
	var _BBCodeArray : Array[Array]
	var _BBCodeChunk : Array[String]
	var flag : bool = false

	for character : String in _DisplayTextArrayCopy:
		if flag == true:
			_BBCodeChunk.append(character)
		elif character == "[":
			_BBCodeChunk.append(character)
			flag = true
		if character == "]":
			flag = false
			"".join(_BBCodeChunk)
			_BBCodeArray.append(_BBCodeChunk.duplicate_deep())
			_BBCodeChunk.clear()

	for array : Array in _BBCodeArray:
		var chunkString : String = "".join(array)
		print(chunkString)
		_displayTextCopy = _displayTextCopy.replace(chunkString, "")
	
	displayText = _displayTextCopy



static func removeBlackoutBBCode() -> void:
	displayText = displayText.replace("[bgcolor=black]", "")
	displayText = displayText.replace("[/bgcolor]", "")


func _removeBBCode(text : String) -> String:
	var textArray : PackedStringArray = text.split("")
	var _BBCodeArray : Array[Array]
	var _BBCodeChunk : Array[String]
	var flag : bool = false

	for character : String in textArray:
		if flag == true:
			_BBCodeChunk.append(character)
		elif character == "[":
			_BBCodeChunk.append(character)
			flag = true
		if character == "]":
			flag = false
			"".join(_BBCodeChunk)
			_BBCodeArray.append(_BBCodeChunk.duplicate_deep())
			_BBCodeChunk.clear()

	for array : Array in _BBCodeArray:
		var chunkString : String = "".join(array)
		print(chunkString)
		text = text.replace(chunkString, "")
	
	return text

func LastWordFinished(status : bool) -> void:
	textFinished = status
