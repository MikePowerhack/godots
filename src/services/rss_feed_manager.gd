extends Node
class_name RSSFeedManager

## Manages multiple RSS feeds from various sources including websites and YouTube
## Signals when feeds are updated or when errors occur

signal feed_updated(feed_name: String, items: Array[Dictionary])
signal feed_error(feed_name: String, error_message: String)
signal all_feeds_loaded()

const DEFAULT_FEEDS := [
	{"name": "Godot Engine", "url": "https://godotengine.org/rss.xml", "enabled": true},
]

var _http_request: HTTPRequest
var _feeds: Array[Dictionary] = []
var _feed_cache: Dictionary = {}
var _loading_count: int = 0
var _cache_lifetime_sec: int = 12 * 60 * 60  # 12 hours


func _ready() -> void:
	_http_request = HTTPRequest.new()
	add_child(_http_request)
	load_feeds()


func load_feeds() -> void:
	"""Load feeds from cache or use defaults"""
	var cached_feeds = Cache.get_value("rss_feeds", "feeds", [])
	if cached_feeds.is_empty():
		_feeds = DEFAULT_FEEDS.duplicate(true)
	else:
		_feeds = cached_feeds
	
	# Load cached feed data
	var cached_data = Cache.get_value("rss_feeds", "cache", {})
	if not cached_data.is_empty():
		_feed_cache = cached_data


func save_feeds() -> void:
	"""Save feed list to cache"""
	Cache.set_value("rss_feeds", "feeds", _feeds)
	Cache.save()


func save_cache() -> void:
	"""Save feed cache to disk"""
	Cache.set_value("rss_feeds", "cache", _feed_cache)
	Cache.save()


func add_feed(name: String, url: String, enabled: bool = true) -> void:
	"""Add a new RSS feed"""
	for feed in _feeds:
		if feed["url"] == url:
			feed["name"] = name
			feed["enabled"] = enabled
			save_feeds()
			return
	
	_feeds.append({"name": name, "url": url, "enabled": enabled})
	save_feeds()


func remove_feed(url: String) -> void:
	"""Remove an RSS feed by URL"""
	_feeds = _feeds.filter(func(f): return f["url"] != url)
	_feed_cache.erase(url)
	save_feeds()
	save_cache()


func enable_feed(url: String, enabled: bool) -> void:
	"""Enable or disable a feed"""
	for feed in _feeds:
		if feed["url"] == url:
			feed["enabled"] = enabled
			break
	save_feeds()


func get_enabled_feeds() -> Array[Dictionary]:
	"""Get list of enabled feeds"""
	return _feeds.filter(func(f): return f["enabled"])


func refresh_all_feeds() -> void:
	"""Refresh all enabled feeds"""
	var enabled_feeds = get_enabled_feeds()
	if enabled_feeds.is_empty():
		emit_signal("all_feeds_loaded")
		return
	
	_loading_count = enabled_feeds.size()
	for feed in enabled_feeds:
		_refresh_feed_async(feed)


func _refresh_feed_async(feed: Dictionary) -> void:
	"""Refresh a single feed asynchronously"""
	var should_refresh = true
	var last_checked = _feed_cache.get(feed["url"], {}).get("last_checked", 0)
	var current_time = int(Time.get_unix_time_from_system())
	
	if current_time - last_checked < _cache_lifetime_sec:
		should_refresh = false
	
	if should_refresh:
		await _fetch_feed(feed)
	else:
		_load_from_cache(feed)
	
	_loading_count -= 1
	if _loading_count <= 0:
		emit_signal("all_feeds_loaded")


func _fetch_feed(feed: Dictionary) -> void:
	"""Fetch and parse RSS feed from URL"""
	var headers = PackedStringArray([Config.AGENT_HEADER])
	_http_request.request(feed["url"], headers, HTTPClient.METHOD_GET)
	var response: Array = await _http_request.request_completed
	
	var result = response[0] as int
	var body = response[3] as PackedByteArray
	
	if result != HTTPRequest.RESULT_SUCCESS:
		emit_signal("feed_error", feed["name"], "HTTP request failed: %d" % result)
		return
	
	var items = _parse_rss(body, feed["url"])
	if items.is_empty():
		emit_signal("feed_error", feed["name"], "No items found in feed")
		return
	
	# Update cache
	_feed_cache[feed["url"]] = {
		"items": items,
		"last_checked": int(Time.get_unix_time_from_system()),
		"feed_name": feed["name"]
	}
	save_cache()
	
	emit_signal("feed_updated", feed["name"], items)


func _load_from_cache(feed: Dictionary) -> void:
	"""Load feed data from cache"""
	if _feed_cache.has(feed["url"]):
		var cached = _feed_cache[feed["url"]]
		var items = cached.get("items", [])
		if not items.is_empty():
			emit_signal("feed_updated", feed["name"], items)


func _parse_rss(data: PackedByteArray, feed_url: String) -> Array[Dictionary]:
	"""Parse RSS XML data into array of item dictionaries"""
	var items: Array[Dictionary] = []
	
	var xml = XML.new()
	var err = xml.parse_buffer(data)
	if err != OK:
		return items
	
	var root = exml.smart(xml.root)
	
	# Find all item elements (works for RSS and Atom)
	var item_nodes = root.find_smart_child_recursive(exml.Filters.by_name("item"))
	if not item_nodes:
		# Try Atom format
		item_nodes = root.find_smart_child_recursive(exml.Filters.by_name("entry"))
	
	if not item_nodes:
		return items
	
	# Ensure we have an array
	if not item_nodes is Array:
		item_nodes = [item_nodes]
	
	for item_node in item_nodes:
		var item_data = _extract_item_data(item_node, feed_url)
		if not item_data.is_empty():
			items.append(item_data)
	
	return items


func _extract_item_data(item_node: Variant, feed_url: String) -> Dictionary:
	"""Extract relevant data from an RSS/Atom item node"""
	var item: Dictionary = {}
	
	# Title
	var title_node = item_node.find_smart_child_recursive(exml.Filters.by_name("title"))
	if title_node:
		item["title"] = title_node.o.content if title_node.o else ""
	
	# Link/URL
	var link_node = item_node.find_smart_child_recursive(exml.Filters.by_name("link"))
	if link_node:
		if link_node.o.has_attribute("href"):
			# Atom format
			item["link"] = link_node.o.get_attribute("href")
		else:
			item["link"] = link_node.o.content if link_node.o else ""
	
	# Description/Summary
	var desc_node = item_node.find_smart_child_recursive(exml.Filters.by_name("description"))
	if not desc_node:
		desc_node = item_node.find_smart_child_recursive(exml.Filters.by_name("summary"))
	if desc_node:
		item["description"] = desc_node.o.content if desc_node.o else ""
	
	# Publication date
	var pub_date_node = item_node.find_smart_child_recursive(exml.Filters.by_name("pubDate"))
	if not pub_date_node:
		pub_date_node = item_node.find_smart_child_recursive(exml.Filters.by_name("published"))
	if not pub_date_node:
		pub_date_node = item_node.find_smart_child_recursive(exml.Filters.by_name("updated"))
	if pub_date_node:
		item["pub_date"] = pub_date_node.o.content if pub_date_node.o else ""
	
	# Media thumbnail (for YouTube and others)
	var media_node = item_node.find_smart_child_recursive(exml.Filters.by_name("thumbnail"))
	if media_node and media_node.o:
		item["thumbnail"] = media_node.o.get_attribute("url", "")
	
	# Try to get thumbnail from media:content if available
	if not item.has("thumbnail") or item["thumbnail"].is_empty():
		var media_content = item_node.find_smart_child_recursive(exml.Filters.by_name("content"))
		if media_content and media_content.o:
			var media_type = media_content.o.get_attribute("medium", "")
			if media_type == "image" or media_type == "video":
				item["thumbnail"] = media_content.o.get_attribute("url", "")
	
	# Extract video ID for YouTube thumbnails
	if feed_url.contains("youtube.com") or feed_url.contains("youtu.be"):
		if item.has("link") and item["link"].contains("watch?v="):
			var video_id = item["link"].split("v=")[1].split("&")[0]
			if not item.has("thumbnail") or item["thumbnail"].is_empty():
				item["thumbnail"] = "https://img.youtube.com/vi/%s/mqdefault.jpg" % video_id
	
	item["feed_name"] = _get_feed_name_by_url(feed_url)
	item["feed_url"] = feed_url
	
	return item


func _get_feed_name_by_url(url: String) -> String:
	"""Get feed name by URL"""
	for feed in _feeds:
		if feed["url"] == url:
			return feed["name"]
	return url


func get_cached_items(feed_url: String) -> Array[Dictionary]:
	"""Get cached items for a specific feed"""
	if _feed_cache.has(feed_url):
		return _feed_cache[feed_url].get("items", [])
	return []


func get_all_cached_items(limit: int = 50) -> Array[Dictionary]:
	"""Get all cached items from all feeds, sorted by date"""
	var all_items: Array[Dictionary] = []
	
	for feed_url in _feed_cache.keys():
		var cached = _feed_cache[feed_url]
		var items = cached.get("items", [])
		all_items.append_array(items)
	
	# Sort by publication date (newest first)
	all_items.sort_custom(func(a, b): 
		var date_a = a.get("pub_date", "")
		var date_b = b.get("pub_date", "")
		return date_a > date_b
	)
	
	# Limit results
	if all_items.size() > limit:
		all_items.resize(limit)
	
	return all_items


func clear_cache() -> void:
	"""Clear all feed cache"""
	_feed_cache.clear()
	save_cache()
