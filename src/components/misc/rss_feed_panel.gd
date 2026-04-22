extends VBoxContainer
class_name RSSFeedPanel

## A panel for managing RSS feeds - add, remove, and configure feeds from websites and YouTube

signal feed_list_changed()

var _rss_manager: RSSFeedManager
var _feed_list: ItemList
var _add_dialog: AcceptDialog
var _name_input: LineEdit
var _url_input: LineEdit
var _refresh_button: Button


func _ready() -> void:
	_setup_ui()
	_connect_rss_manager()
	_refresh_feed_list()


func _setup_ui() -> void:
	# Header with title and refresh button
	var header = HBoxContainer.new()
	add_child(header)
	
	var title = Label.new()
	title.text = "RSS Feeds"
	title.add_theme_font_size_override("font_size", 16)
	header.add_child(title)
	
	header.add_spacer(true)
	
	_refresh_button = Button.new()
	_refresh_button.text = "Refresh"
	_refresh_button.pressed.connect(_on_refresh_pressed)
	header.add_child(_refresh_button)
	
	# Feed list
	_feed_list = ItemList.new()
	_feed_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_feed_list.item_selected.connect(_on_item_selected)
	add_child(_feed_list)
	
	# Buttons container
	var buttons = HBoxContainer.new()
	add_child(buttons)
	
	var add_button = Button.new()
	add_button.text = "Add Feed"
	add_button.pressed.connect(_show_add_dialog)
	buttons.add_child(add_button)
	
	var remove_button = Button.new()
	remove_button.text = "Remove Selected"
	remove_button.pressed.connect(_on_remove_pressed)
	buttons.add_child(remove_button)
	
	# Create add dialog
	_create_add_dialog()


func _create_add_dialog() -> void:
	_add_dialog = AcceptDialog.new()
	_add_dialog.title = "Add RSS Feed"
	_add_dialog.min_size = Vector2(400, 200)
	add_child(_add_dialog)
	
	var vbox = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_add_dialog.add_child(vbox)
	
	# Name input
	var name_label = Label.new()
	name_label.text = "Feed Name:"
	vbox.add_child(name_label)
	
	_name_input = LineEdit.new()
	_name_input.placeholder_text = "e.g., Godot Engine, My YouTube Channel"
	vbox.add_child(_name_input)
	
	# URL input
	var url_label = Label.new()
	url_label.text = "Feed URL:"
	vbox.add_child(url_label)
	
	_url_input = LineEdit.new()
	_url_input.placeholder_text = "https://example.com/rss.xml or https://www.youtube.com/feeds/videos.xml?channel_id=..."
	vbox.add_child(_url_input)
	
	# Helper text
	var help_label = Label.new()
	help_label.text = "Examples:\n• YouTube: https://www.youtube.com/feeds/videos.xml?channel_id=CHANNEL_ID\n• Godot: https://godotengine.org/rss.xml"
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	help_label.add_theme_color_override("font_color", Color.GRAY)
	vbox.add_child(help_label)
	
	_add_dialog.confirmed.connect(_on_add_confirmed)


func _connect_rss_manager() -> void:
	var tree = get_tree()
	_rss_manager = tree.get_first_node_in_group("rss_manager") as RSSFeedManager
	
	if not _rss_manager:
		_rss_manager = RSSFeedManager.new()
		_rss_manager.set_name("RSSFeedManager")
		tree.root.add_child(_rss_manager)
		_rss_manager.add_to_group("rss_manager")
	
	_rss_manager.feed_updated.connect(_on_feed_updated)


func _refresh_feed_list() -> void:
	"""Refresh the feed list display"""
	_feed_list.clear()
	
	if not _rss_manager:
		return
	
	var feeds = _rss_manager.get_enabled_feeds()
	for feed in feeds:
		var name = feed.get("name", "Unknown")
		var url = feed.get("url", "")
		var icon = _get_feed_icon(url)
		
		# Check if feed has items in cache
		var items = _rss_manager.get_cached_items(url)
		var item_count = items.size()
		var tooltip = "%s\n%s\n%d items cached" % [name, url, item_count]
		
		var idx = _feed_list.add_item("%s (%d)" % [name, item_count], icon)
		_feed_list.set_item_tooltip(idx, tooltip)
		_feed_list.set_item_metadata(idx, feed)


func _get_feed_icon(url: String) -> Texture2D:
	"""Get appropriate icon based on feed URL"""
	if url.contains("youtube.com") or url.contains("youtu.be"):
		# YouTube icon would go here
		pass
	elif url.contains("godotengine.org"):
		# Godot icon would go here
		pass
	
	# Return null (default icon)
	return null


func _show_add_dialog() -> void:
	_name_input.clear()
	_url_input.clear()
	_add_dialog.popup_centered()


func _on_add_confirmed() -> void:
	"""Handle adding a new feed"""
	var name = _name_input.text.strip_edges()
	var url = _url_input.text.strip_edges()
	
	if name.is_empty():
		name = "Unnamed Feed"
	
	if url.is_empty():
		return
	
	# Validate URL format
	if not (url.begins_with("http://") or url.begins_with("https://")):
		_show_error("URL must start with http:// or https://")
		return
	
	_rss_manager.add_feed(name, url)
	_refresh_feed_list()
	emit_signal("feed_list_changed")
	
	# Trigger immediate refresh for this feed
	_rss_manager.refresh_all_feeds()


func _on_remove_pressed() -> void:
	"""Remove selected feed"""
	var idx = _feed_list.get_selected_items()[0] if _feed_list.get_selected_items().size() > 0 else -1
	if idx == -1:
		return
	
	var feed = _feed_list.get_item_metadata(idx)
	if feed and feed.has("url"):
		var confirm = ConfirmationDialog.new()
		confirm.dialog_text = "Remove feed '%s'?" % feed["name"]
		add_child(confirm)
		confirm.confirmed.connect(func(): 
			_rss_manager.remove_feed(feed["url"])
			_refresh_feed_list()
			emit_signal("feed_list_changed")
		)
		confirm.popup_centered()


func _on_item_selected(idx: int) -> void:
	"""Handle item selection"""
	var feed = _feed_list.get_item_metadata(idx)
	if feed and feed.has("url"):
		var items = _rss_manager.get_cached_items(feed["url"])
		if items.is_empty():
			# No cached items, trigger refresh
			_rss_manager.refresh_all_feeds()


func _on_feed_updated(feed_name: String, items: Array[Dictionary]) -> void:
	"""Handle feed update"""
	_refresh_feed_list()


func _on_refresh_pressed() -> void:
	"""Manual refresh all feeds"""
	if _rss_manager:
		_rss_manager.clear_cache()
		_rss_manager.refresh_all_feeds()


func _show_error(message: String) -> void:
	"""Show error dialog"""
	var dialog = AcceptDialog.new()
	dialog.dialog_text = message
	dialog.title = "Error"
	add_child(dialog)
	dialog.popup_centered()
	dialog.confirmed.connect(dialog.queue_free)


func _exit_tree() -> void:
	if _rss_manager:
		if _rss_manager.feed_updated.is_connected(_on_feed_updated):
			_rss_manager.feed_updated.disconnect(_on_feed_updated)
