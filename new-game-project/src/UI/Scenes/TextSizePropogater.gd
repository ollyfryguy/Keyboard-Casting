extends MarginContainer
class_name TextDisplayScript

@export var textLabel : RichTextLabel

var textFinished : bool = false

var tempFlag : bool = false


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var _resX : float = get_viewport().get_visible_rect().size.x
	var _padding : float = get_theme_constant("margin_left") + get_theme_constant("margin_right")
	textLabel.custom_maximum_size = Vector2((_resX - _padding), -1.0)
	
	GlobalActiveList.finishedLastWordQueried.connect(LastWordFinished)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if textFinished == false and GlobalActiveList.UsedList + GlobalActiveList.ActiveList == GlobalActiveList.KnownText:
		textLabel.text = grayOutText(GlobalActiveList.UsedList) + GlobalActiveList.ActiveList
		tempFlag = false
	elif textFinished == true:
		textLabel.text = redOutText(GlobalActiveList.KnownText)

static func escapeBBCode(text: String) -> String:
	text = text.replace("[", "[lb]")
	text = text.replace("]", "[rb]")
	return text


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
	var _KnownTextArrayCopy : PackedStringArray = GlobalActiveList.KnownTextArray

	color = color.to_lower()

	for index in textArrayIndices:
		var _char : String = _KnownTextArrayCopy.get(index)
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

		_KnownTextArrayCopy.set(index, _modifiedChar)
	var _KnownTextString : String = "".join(_KnownTextArrayCopy)
	GlobalActiveList.KnownText = _KnownTextString

	# Verification Check
	pass


static func removeBBCode() -> void:
	var _KnownTextArrayCopy : PackedStringArray = GlobalActiveList.KnownTextArray
	var _KnownTextString : String = "".join(_KnownTextArrayCopy)
	var _BBCodeArray : Array[Array]
	var _BBCodeChunk : Array[String]
	var flag : bool = false

	for character : String in _KnownTextArrayCopy:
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
		_KnownTextString = _KnownTextString.replace(chunkString, "")
	
	GlobalActiveList.KnownText = _KnownTextString


func LastWordFinished(status : bool) -> void:
	textFinished = status
