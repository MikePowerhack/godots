# RSS Feed and News Bar System for Godot

This implementation provides a complete RSS feed management system with support for news websites and YouTube channels.

## Components Overview

### 1. RSSFeedManager (`src/services/rss_feed_manager.gd`)
The core service that manages RSS feeds, caching, and parsing.

**Features:**
- Add/remove/enable/disable RSS feeds
- Automatic caching with configurable lifetime (default: 12 hours)
- Support for both RSS and Atom feed formats
- YouTube thumbnail extraction
- Signal-based updates

**Usage Example:**
```gdscript
# Get or create the RSS manager
var rss_manager = get_node_or_null("/root/RSSFeedManager")
if not rss_manager:
    rss_manager = RSSFeedManager.new()
    get_tree().root.add_child(rss_manager)

# Add feeds
rss_manager.add_feed("Godot Engine", "https://godotengine.org/rss.xml")
rss_manager.add_feed("My YouTube Channel", "https://www.youtube.com/feeds/videos.xml?channel_id=YOUR_CHANNEL_ID")

# Connect to signals
rss_manager.feed_updated.connect(_on_feed_updated)
rss_manager.all_feeds_loaded.connect(_on_all_feeds_loaded)

# Refresh all feeds
rss_manager.refresh_all_feeds()

# Get cached items
var items = rss_manager.get_all_cached_items(50)
for item in items:
    print(item.title, " - ", item.link)
```

### 2. NewsBar (`src/components/misc/news_bar.gd`)
A scrolling ticker-style news bar for displaying headlines.

**Features:**
- Horizontal scrolling marquee effect
- Pause on hover
- Auto-refresh timer
- Clickable links
- Multiple feed support

**Usage Example:**
```gdscript
# Create and add to scene
var news_bar = NewsBar.new()
news_bar.scroll_speed = 50.0
news_bar.pause_on_hover = true
news_bar.max_items = 10
news_bar.update_interval = 300.0  # 5 minutes

# Add to your UI
add_child(news_bar)

# Add custom feeds
news_bar.add_feed("Tech News", "https://example.com/rss.xml")
news_bar.add_feed("YouTube Channel", "https://www.youtube.com/feeds/videos.xml?channel_id=...")

# Manual refresh
news_bar.refresh()
```

### 3. RSSFeedPanel (`src/components/misc/rss_feed_panel.gd`)
A management panel for configuring RSS feeds.

**Features:**
- Visual list of configured feeds
- Add new feeds with validation
- Remove feeds with confirmation
- Shows cached item count
- Refresh button

**Usage Example:**
```gdscript
var feed_panel = RSSFeedPanel.new()
feed_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
add_child(feed_panel)

feed_panel.feed_list_changed.connect(_on_feed_list_changed)
```

### 4. RSSFeedViewer (`src/components/misc/rss_feed_viewer.gd`)
A grid-based viewer for displaying RSS items with thumbnails.

**Features:**
- Grid layout with thumbnails
- YouTube video thumbnail support
- Clickable titles that open in browser
- Shows feed name and publication date
- Loading indicator

**Usage Example:**
```gdscript
var feed_viewer = RSSFeedViewer.new()
feed_viewer.thumbnail_size = Vector2(160, 90)
feed_viewer.max_items_display = 20
feed_viewer.size_flags_vertical = Control.SIZE_EXPAND_FILL
add_child(feed_viewer)

feed_viewer.item_selected.connect(_on_item_selected)
```

## YouTube RSS Feed URLs

To add YouTube channels, use this format:
```
https://www.youtube.com/feeds/videos.xml?channel_id=CHANNEL_ID
```

To find a channel ID:
1. Go to the YouTube channel page
2. View page source (Ctrl+U)
3. Search for "channel_id"
4. Copy the UC... value

Example:
```
https://www.youtube.com/feeds/videos.xml?channel_id=UCqJ-Xo29CKyLTjn6z2XwYAw
```

## Integration with Existing Code

The existing `news_button.gd` already fetches Godot news. You can enhance it by using the RSS manager:

```gdscript
# In your existing news_button.gd or similar
var rss_manager = get_tree().get_first_node_in_group("rss_manager") as RSSFeedManager

if rss_manager:
    rss_manager.feed_updated.connect(func(feed_name, items):
        if feed_name == "Godot Engine" and items.size() > 0:
            var item = items[0]
            text = "%s %s" % [tr("News:"), item.title]
            uri = item.link
    )
```

## Adding to Main Scene

To integrate into your main GUI (`gui_main.tscn`):

1. **Add News Bar at Bottom:**
   ```gdscript
   # In gui_main.gd _ready()
   var news_bar = NewsBar.new()
   news_bar.custom_minimum_size.y = 40
   $GuiBase/MainVBox.add_child(news_bar)
   news_bar.move_child(news_bar, $GuiBase/MainVBox.get_child_count() - 1)
   ```

2. **Add RSS Management Tab:**
   ```gdscript
   var feed_panel = RSSFeedPanel.new()
   $GuiBase/MainVBox/Content/VBoxContainer/TabContainer.add_child(feed_panel)
   ```

3. **Add RSS Viewer Tab:**
   ```gdscript
   var feed_viewer = RSSFeedViewer.new()
   $GuiBase/MainVBox/Content/VBoxContainer/TabContainer.add_child(feed_viewer)
   ```

## Configuration

### Cache Settings
Modify cache lifetime in RSSFeedManager:
```gdscript
_rss_manager._cache_lifetime_sec = 6 * 60 * 60  # 6 hours
```

### Default Feeds
Customize default feeds by modifying the `DEFAULT_FEEDS` constant:
```gdscript
const DEFAULT_FEEDS := [
    {"name": "Godot Engine", "url": "https://godotengine.org/rss.xml", "enabled": true},
    {"name": "Godot YouTube", "url": "https://www.youtube.com/feeds/videos.xml?channel_id=UCqJ-Xo29CKyLTjn6z2XwYAw", "enabled": true},
]
```

## API Reference

### RSSFeedManager Signals
- `feed_updated(feed_name: String, items: Array[Dictionary])` - Emitted when a feed is updated
- `feed_error(feed_name: String, error_message: String)` - Emitted on error
- `all_feeds_loaded()` - Emitted when all feeds have been processed

### RSSFeedManager Methods
- `add_feed(name, url, enabled=true)` - Add a new feed
- `remove_feed(url)` - Remove a feed
- `enable_feed(url, enabled)` - Enable/disable a feed
- `get_enabled_feeds()` - Get list of enabled feeds
- `refresh_all_feeds()` - Refresh all enabled feeds
- `get_cached_items(feed_url)` - Get cached items for a feed
- `get_all_cached_items(limit=50)` - Get items from all feeds
- `clear_cache()` - Clear all cached data

### Item Dictionary Structure
Each RSS item contains:
```gdscript
{
    "title": "Item title",
    "link": "https://example.com/article",
    "description": "Item description or summary",
    "pub_date": "Publication date string",
    "thumbnail": "Thumbnail image URL",
    "feed_name": "Name of the feed",
    "feed_url": "URL of the feed"
}
```

## Notes

- All components automatically create an RSSFeedManager if one doesn't exist
- Feeds are cached to reduce network requests
- YouTube thumbnails are automatically generated from video IDs
- The system supports both RSS 2.0 and Atom 1.0 formats
- HTTP proxy settings from Config are respected
