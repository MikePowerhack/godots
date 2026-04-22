extends Control
class_name NewsBar

## A news bar component that displays RSS feed items in a scrolling ticker
## Supports multiple feeds from websites and YouTube

@export var scroll_speed: float = 50.0  # Pixels per second
@export var pause_on_hover: bool = true
@export var max_items: int = 10
@export var update_interval: float = 300.0  # Seconds between auto-refreshes

var _rss_manager: RSSFeedManager
var _news_items: Array[Dictionary] = []
var _current_index: int = 0
var _scroll_position: float = 0.0
var _is_paused: bool = false
var _update_timer: Timer
var _scroll_timer: Timer
var _content_label: RichTextLabel
var _container: HBoxContainer


func _ready() -> void:
	_setup_ui()
	_setup_timers()
	_connect_rss_manager()
	_load_news()


func _setup_ui() -> void:
	# Create container for the news bar
	var panel = Panel.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	
	_container = HBoxContainer.new()
	_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_container.add_theme_constant_override("separation", 50)
	panel.add_child(_container)
	
	# Create label for displaying news
	_content_label = RichTextLabel.new()
	_content_label.bbcode_enabled = true
	_content_label.scroll_active = false
	_content_label.fit_content = true
	_content_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_label.add_theme_constant_override("line_separation", 4)
	_container.add_child(_content_label)
	
	# Connect hover events
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _setup_timers() -> void:
	# Auto-update timer
	_update_timer = Timer.new()
	_update_timer.wait_time = update_interval
	_update_timer.autostart = true
	_update_timer.timeout.connect(_load_news)
	add_child(_update_timer)
	
	# Scroll animation timer
	_scroll_timer = Timer.new()
	_scroll_timer.wait_time = 0.02  # 50 FPS
	_scroll_timer.autostart = true
	_scroll_timer.timeout.connect(_on_scroll_timer_timeout)
	add_child(_scroll_timer)


func _connect_rss_manager() -> void:
	# Get or create RSS manager
	var tree = get_tree()
	_rss_manager = tree.get_first_node_in_group("rss_manager") as RSSFeedManager
	
	if not _rss_manager:
		_rss_manager = RSSFeedManager.new()
		_rss_manager.set_name("RSSFeedManager")
		tree.root.add_child(_rss_manager)
		_rss_manager.add_to_group("rss_manager")
	
	_rss_manager.feed_updated.connect(_on_feed_updated)
	_rss_manager.all_feeds_loaded.connect(_on_all_feeds_loaded)


func _load_news() -> void:
	"""Load news from RSS manager"""
	if _rss_manager:
		_rss_manager.refresh_all_feeds()
	else:
		# Fallback to default Godot news if no manager
		await _load_default_news()


func _load_default_news() -> void:
	"""Fallback method to load Godot news directly"""
	var http_request = HTTPRequest.new()
	add_child(http_request)
	
	var headers = PackedStringArray([Config.AGENT_HEADER])
	http_request.request("https://godotengine.org/rss.xml", headers, HTTPClient.METHOD_GET)
	var response: Array = await http_request.request_completed
	http_request.queue_free()
	
	if response[0] == HTTPRequest.RESULT_SUCCESS:
		var items = _parse_simple_rss(response[3])
		_update_news_items(items)


func _parse_simple_rss(data: PackedByteArray) -> Array[Dictionary]:
	"""Simple RSS parser for fallback"""
	var items: Array[Dictionary] = []
	var xml = XML.new()
	
	if xml.parse_buffer(data) != OK:
		return items
	
	var root = exml.smart(xml.root)
	var item_nodes = root.find_smart_child_recursive(exml.Filters.by_name("item"))
	
	if not item_nodes:
		return items
	
	if not item_nodes is Array:
		item_nodes = [item_nodes]
	
	for item_node in item_nodes:
		var item: Dictionary = {}
		
		var title_node = item_node.find_smart_child_recursive(exml.Filters.by_name("title"))
		if title_node:
			item["title"] = title_node.o.content if title_node.o else ""
		
		var link_node = item_node.find_smart_child_recursive(exml.Filters.by_name("link"))
		if link_node:
			item["link"] = link_node.o.content if link_node.o else ""
		
		if not item.is_empty():
			items.append(item)
	
	return items


func _on_feed_updated(feed_name: String, items: Array[Dictionary]) -> void:
	"""Handle feed update from RSS manager"""
	for item in items:
		if not _news_items.any(func(i): return i.get("link", "") == item.get("link", "")):
			_news_items.append(item)
	
	# Limit items
	if _news_items.size() > max_items:
		_news_items.resize(max_items)
	
	_update_display()


func _on_all_feeds_loaded() -> void:
	"""Handle all feeds loaded"""
	if _news_items.is_empty():
		# Load cached items if no new items
		var cached = _rss_manager.get_all_cached_items(max_items)
		_update_news_items(cached)


func _update_news_items(items: Array[Dictionary]) -> void:
	"""Update news items array"""
	_news_items.clear()
	_news_items.append_array(items)
	_current_index = 0
	_update_display()


func _update_display() -> void:
	"""Update the display with current news items"""
	if _news_items.is_empty():
		_content_label.text = "[center]No news available[/center]"
		return
	
	var bbcode := ""
	for i in range(min(_news_items.size(), 5)):  # Show up to 5 items at once
		var item = _news_items[i]
		var title = item.get("title", "Untitled")
		var link = item.get("link", "")
		var feed_name = item.get("feed_name", "Unknown")
		
		if link:
			bbcode += "[url=%s][color=#64b5f6]%s[/color][/url]" % [link, title]
		else:
			bbcode += "[color=#ffffff]%s[/color]" % title
		
		bbcode += " [color=#888888](%s)[/color]" % feed_name
		
		if i < min(_news_items.size(), 5) - 1:
			bbcode += "    •    "
	
	_content_label.text = bbcode


func _on_scroll_timer_timeout() -> void:
	"""Handle scroll animation"""
	if _is_paused:
		return
	
	_scroll_position += scroll_speed * _scroll_timer.wait_time
	
	# Simple marquee effect - reset after content width
	var content_width = _content_label.size.x
	if _scroll_position > content_width + size.x:
		_scroll_position = -content_width


func _on_mouse_entered() -> void:
	"""Pause scrolling on mouse enter"""
	if pause_on_hover:
		_is_paused = true


func _on_mouse_exited() -> void:
	"""Resume scrolling on mouse exit"""
	_is_paused = false


func add_feed(name: String, url: String) -> void:
	"""Add a new RSS feed"""
	if _rss_manager:
		_rss_manager.add_feed(name, url)
		_load_news()


func remove_feed(url: String) -> void:
	"""Remove an RSS feed"""
	if _rss_manager:
		_rss_manager.remove_feed(url)
		_load_news()


func refresh() -> void:
	"""Manually refresh news"""
	_news_items.clear()
	_load_news()


func _exit_tree() -> void:
	if _rss_manager:
		_rss_manager.feed_updated.disconnect(_on_feed_updated)
		_rss_manager.all_feeds_loaded.disconnect(_on_all_feeds_loaded)
