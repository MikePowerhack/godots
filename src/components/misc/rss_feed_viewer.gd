extends VBoxContainer
class_name RSSFeedViewer

## A panel for viewing RSS feed items from multiple sources including YouTube
## Displays items with thumbnails, titles, and publication dates

signal item_selected(item: Dictionary)

@export var thumbnail_size: Vector2 = Vector2(160, 90)
@export var max_items_display: int = 20

var _rss_manager: RSSFeedManager
var _items_container: GridContainer
var _refresh_button: Button
var _loading_label: Label


func _ready() -> void:
	_setup_ui()
	_connect_rss_manager()
	_load_items()


func _setup_ui() -> void:
	# Header
	var header = HBoxContainer.new()
	add_child(header)
	
	var title = Label.new()
	title.text = "RSS Feed Reader"
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)
	
	header.add_spacer(true)
	
	_refresh_button = Button.new()
	_refresh_button.text = "↻ Refresh"
	_refresh_button.pressed.connect(_on_refresh_pressed)
	header.add_child(_refresh_button)
	
	# Loading indicator
	_loading_label = Label.new()
	_loading_label.text = "Loading..."
	_loading_label.visible = false
	_loading_label.add_theme_color_override("font_color", Color.GRAY)
	add_child(_loading_label)
	
	# Scroll container for items
	var scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	
	# Items grid
	_items_container = GridContainer.new()
	_items_container.columns = 3
	_items_container.add_theme_constant_override("h_separation", 10)
	_items_container.add_theme_constant_override("v_separation", 10)
	scroll.add_child(_items_container)


func _connect_rss_manager() -> void:
	var tree = get_tree()
	_rss_manager = tree.get_first_node_in_group("rss_manager") as RSSFeedManager
	
	if not _rss_manager:
		_rss_manager = RSSFeedManager.new()
		_rss_manager.set_name("RSSFeedManager")
		tree.root.add_child(_rss_manager)
		_rss_manager.add_to_group("rss_manager")
	
	_rss_manager.all_feeds_loaded.connect(_on_all_feeds_loaded)


func _load_items() -> void:
	"""Load and display RSS items"""
	_show_loading(true)
	
	if _rss_manager:
		_rss_manager.refresh_all_feeds()
	else:
		_show_loading(false)


func _show_loading(show: bool) -> void:
	_loading_label.visible = show
	_refresh_button.disabled = show


func _on_all_feeds_loaded() -> void:
	"""Handle all feeds loaded"""
	_show_loading(false)
	_display_items()


func _display_items() -> void:
	"""Display all cached items"""
	_items_container.get_children().forEach(func(c): c.queue_free())
	
	if not _rss_manager:
		return
	
	var items = _rss_manager.get_all_cached_items(max_items_display)
	
	if items.is_empty():
		var no_items = Label.new()
		no_items.text = "No items available. Add some RSS feeds to get started."
		no_items.autowrap_mode = TextServer.AUTOWRAP_WORD
		_items_container.add_child(no_items)
		return
	
	for item in items:
		var card = _create_item_card(item)
		_items_container.add_child(card)


func _create_item_card(item: Dictionary) -> Panel:
	"""Create a visual card for an RSS item"""
	var card = Panel.new()
	card.custom_minimum_size = Vector2(thumbnail_size.x + 20, 0)
	
	var vbox = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	vbox.add_theme_constant_override("separation", 5)
	card.add_child(vbox)
	
	# Thumbnail
	var texture_rect = TextureRect.new()
	texture_rect.custom_minimum_size = thumbnail_size
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	
	var thumbnail_url = item.get("thumbnail", "")
	if thumbnail_url.is_empty():
		# Try to generate thumbnail for YouTube videos
		if item.has("link") and item["link"].contains("watch?v="):
			var video_id = item["link"].split("v=")[1].split("&")[0]
			thumbnail_url = "https://img.youtube.com/vi/%s/mqdefault.jpg" % video_id
	
	if thumbnail_url:
		_load_thumbnail(texture_rect, thumbnail_url)
	else:
		# Placeholder color
		texture_rect.modulate = Color.DARK_GRAY
	
	vbox.add_child(texture_rect)
	
	# Title
	var title = RichTextLabel.new()
	title.bbcode_enabled = true
	title.fit_content = true
	title.add_theme_color_override("font_color", Color.WHITE)
	
	var item_title = item.get("title", "Untitled")
	var link = item.get("link", "")
	
	if link:
		title.text = "[url=%s]%s[/url]" % [link, item_title]
	else:
		title.text = item_title
	
	title.gui_input.connect(func(event): 
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if link:
				OS.shell_open(link)
			emit_signal("item_selected", item)
	)
	vbox.add_child(title)
	
	# Feed name and date
	var meta = HBoxContainer.new()
	meta.add_theme_constant_override("separation", 5)
	vbox.add_child(meta)
	
	var feed_name = Label.new()
	feed_name.text = item.get("feed_name", "Unknown")
	feed_name.add_theme_color_override("font_color", Color.GRAY)
	feed_name.add_theme_font_size_override("font_size", 10)
	meta.add_child(feed_name)
	
	meta.add_spacer(true)
	
	var pub_date = item.get("pub_date", "")
	if pub_date:
		var date_label = Label.new()
		date_label.text = _format_date(pub_date)
		date_label.add_theme_color_override("font_color", Color.GRAY)
		date_label.add_theme_font_size_override("font_size", 10)
		meta.add_child(date_label)
	
	return card


func _load_thumbnail(texture_rect: TextureRect, url: String) -> void:
	"""Load thumbnail image from URL"""
	var http_request = HTTPRequest.new()
	add_child(http_request)
	
	http_request.request_completed.connect(func(result, code, headers, body):
		if result == HTTPRequest.RESULT_SUCCESS:
			var img = Image.new()
			var format = Image.FORMAT_UNKNOWN
			
			# Try to detect image format
			if url.ends_with(".png"):
				format = Image.FORMAT_RGBA8
			elif url.ends_with(".jpg") or url.ends_with(".jpeg"):
				format = Image.FORMAT_RGB8
			
			var err = img.load_jpg_from_buffer(body) if format == Image.FORMAT_RGB8 else img.load_png_from_buffer(body)
			
			if err == OK:
				var texture = ImageTexture.create_from_image(img)
				texture_rect.texture = texture
			else:
				texture_rect.modulate = Color.DARK_GRAY
		
		http_request.queue_free()
	)
	
	http_request.request(url, PackedStringArray([Config.AGENT_HEADER]), HTTPClient.METHOD_GET)


func _format_date(date_string: String) -> String:
	"""Format date string for display"""
	# Simple date formatting - could be enhanced with proper date parsing
	if date_string.is_empty():
		return ""
	
	# Try to parse common date formats
	var date = Time.get_datetime_dict_from_datetime_string(date_string, true)
	if date.is_empty():
		return date_string.substr(0, min(10, date_string.length()))
	
	return "%04d-%02d-%02d" % [date.year, date.month, date.day]


func _on_refresh_pressed() -> void:
	"""Manual refresh"""
	if _rss_manager:
		_rss_manager.clear_cache()
		_load_items()


func add_feed(name: String, url: String) -> void:
	"""Add a new feed"""
	if _rss_manager:
		_rss_manager.add_feed(name, url)
		_load_items()


func _exit_tree() -> void:
	if _rss_manager:
		if _rss_manager.all_feeds_loaded.is_connected(_on_all_feeds_loaded):
			_rss_manager.all_feeds_loaded.disconnect(_on_all_feeds_loaded)
