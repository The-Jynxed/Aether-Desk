// The desktop window: header, side bar, Home, settings pages. Everything is drawn in code, so there is no .fla.
// AED_Apps.psc and AED_Settings.psc call the _root functions set up in main().
// Skyrim reuses the first spelling it saw of a word, so text can arrive with other capitals. Hence the
// unusual "aed" names, and capital() and toLowerCase() below.
class AetherShell {
	static var W:Number = 1280;
	static var H:Number = 720;
	static var HEAD:Number = 52;
	static var BAR:Number = 92;
	static var FOOT:Number = 28;
	static var ROW:Number = 66;
	static var COLS:Number = 4;
	static var TILE_W:Number = 268;
	static var TILE_H:Number = 116;
	static var GAP:Number = 16;
	static var LEFT:Number = 124;
	static var GRID_Y:Number = 140;
	static var PAGE_Y:Number = 124;
	static var PAGE_ROW:Number = 42;
	static var SET_X:Number = 352;
	static var SET_W:Number = 904;
	static var CTL_W:Number = 340;
	static var TRACK:Number = 180;

	static var INK:Number = 0x0D1218;
	static var PANEL:Number = 0x151D26;
	static var HOVER:Number = 0x22303C;
	static var LINE:Number = 0x33434F;
	static var AETHER:Number = 0x7FD6E8;
	static var TEXT:Number = 0xE9EEF1;
	static var MUTED:Number = 0x9BAAB4;

	static var FONT:String = "$EverywhereMediumFont";
	static var BOLD:String = "$EverywhereBoldFont";

	static var root:MovieClip;
	static var tiles:MovieClip;
	static var rail:MovieClip;
	static var empty:TextField;
	static var tileCount:Number = 0;
	static var railCount:Number = 0;
	static var waited:Number = 0;

	// Settings: page 0 is Aether Desk itself, page n is add-on n - 1.
	static var home:MovieClip;
	static var settings:MovieClip;
	static var pages:MovieClip;
	static var rows:MovieClip;
	static var backdrop:MovieClip;
	static var pageCount:Number = 0;
	static var rowCount:Number = 0;
	static var rowsHigh:Number = 0;
	static var page:Number = -1;
	static var typing:MovieClip = null;
	static var capturing:MovieClip = null;
	static var dragging:MovieClip = null;

	static function main(mc:MovieClip):Void {
		root = mc;
		Stage.scaleMode = "showAll";
		backdrop = child(root, "backdrop");
		box(backdrop, -W, -H, W * 3, H * 3, INK, 100);

		makeRail();
		makeHome();
		makeSettings();
		makeHeader();
		showHome();

		root.aedClearApps = function() { AetherShell.clearApps(); };
		root.aedAddApp = function(id:String, name:String, desc:String, icon:String, home:String, bar:String, hasSettings:String, hasEvent:String) {
			AetherShell.addApp(Number(id), name, desc, icon, home != "0", bar != "0", hasSettings != "0", hasEvent != "0");
		};
		root.aedAppsReady = function() { AetherShell.appsReady(); };

		root.aedSetBackground = function(percent:Number) { AetherShell.backdrop._alpha = percent; };
		// id, type, label, help, value, min, max, step, then a list's options
		root.aedAddSetting = function() { AetherShell.addSetting(arguments); };
		root.aedPageReady = function(id:String) { AetherShell.pageReady(Number(id)); };
		root.aedSetValue = function(id:String, value:String) { AetherShell.setValue(Number(id), value); };
		root.aedStopTyping = function() { AetherShell.stopTyping(false); };
		// SKSE calls this with the key pressed after StartRemapMode.
		root.EndRemapMode = function(code:Number) { AetherShell.captured(code); };
		root.onMouseMove = function() { AetherShell.dragMove(); };

		var keys:Object = new Object();
		keys.onKeyDown = function() { if (Key.getCode() == Key.ENTER) AetherShell.stopTyping(true); };
		Key.addListener(keys);

		var wheel:Object = new Object();
		wheel.onMouseWheel = function(delta:Number) { AetherShell.scroll(delta); };
		Mouse.addListener(wheel);

		// SKSE adds its functions just after the file loads, so wait for them.
		root.onEnterFrame = function() {
			AetherShell.waited++;
			if (_global["skse"] != undefined && AetherShell.waited > 1) {
				delete this.onEnterFrame;
				AetherShell.send("AetherDesk_WindowReady", 0);
			}
		};
	}

	static function send(eventName:String, num:Number):Void {
		_global["skse"].SendModEvent(eventName, "", num);
	}

	static function sendText(eventName:String, str:String, num:Number):Void {
		_global["skse"].SendModEvent(eventName, str, num);
	}

	// ---- drawing helpers

	static function box(mc:MovieClip, x:Number, y:Number, w:Number, h:Number, color:Number, alpha:Number):Void {
		mc.beginFill(color, alpha);
		mc.moveTo(x, y);
		mc.lineTo(x + w, y);
		mc.lineTo(x + w, y + h);
		mc.lineTo(x, y + h);
		mc.lineTo(x, y);
		mc.endFill();
	}

	static function capital(str:String):String {
		return str.charAt(0).toUpperCase() + str.substr(1);
	}

	static function child(parent:MovieClip, name:String):MovieClip {
		return parent.createEmptyMovieClip(name, parent.getNextHighestDepth());
	}

	static function label(mc:MovieClip, name:String, str:String, x:Number, y:Number, w:Number, size:Number, color:Number, font:String, align:String):TextField {
		mc.createTextField(name, mc.getNextHighestDepth(), x, y, w, size + 10);
		var tf:TextField = mc[name];
		var fmt:TextFormat = new TextFormat();
		fmt.font = font;
		fmt.size = size;
		fmt.color = color;
		fmt.align = align;
		tf.selectable = false;
		tf.setNewTextFormat(fmt);
		tf.text = str;
		tf.setTextFormat(fmt);
		var cut:String = str;
		while (tf.textWidth > w - 6 && cut.length > 1) {
			cut = cut.substr(0, cut.length - 1);
			tf.text = cut + "...";
			tf.setTextFormat(fmt);
		}
		return tf;
	}

	// Built-in icons on a 24 x 24 grid: M = move, L = line, O = circle (x, y, radius).
	static function iconPath(name:String):String {
		switch (name.toLowerCase()) {
			case "bell": return "M 5 17 L 7 14 L 7 10 L 9 6.5 L 12 5 L 15 6.5 L 17 10 L 17 14 L 19 17 L 5 17 M 12 5 L 12 3 M 10 19 L 12 20.5 L 14 19";
			case "book": return "M 4 5 L 11 6.5 L 12 7.5 L 13 6.5 L 20 5 L 20 18 L 13 19 L 12 20 L 11 19 L 4 18 L 4 5 M 12 7.5 L 12 20";
			case "chest": return "M 4 10 L 5.5 6 L 18.5 6 L 20 10 L 20 19 L 4 19 L 4 10 L 10.5 10 M 13.5 10 L 20 10 M 10.5 8.5 L 13.5 8.5 L 13.5 13 L 10.5 13 L 10.5 8.5";
			case "gear": return "O 12 12 3 O 12 12 6.5 M 12 5.5 L 12 2.5 M 12 18.5 L 12 21.5 M 5.5 12 L 2.5 12 M 18.5 12 L 21.5 12 M 7.4 7.4 L 5.3 5.3 M 16.6 16.6 L 18.7 18.7 M 7.4 16.6 L 5.3 18.7 M 16.6 7.4 L 18.7 5.3";
			case "globe": return "O 12 12 8.5 M 3.5 12 L 20.5 12 M 12 3.5 L 9 7 L 8 12 L 9 17 L 12 20.5 L 15 17 L 16 12 L 15 7 L 12 3.5";
			case "map": return "M 4 6 L 9 4 L 15 6 L 20 4 L 20 18 L 15 20 L 9 18 L 4 20 L 4 6 M 9 4 L 9 18 M 15 6 L 15 20";
			case "person": return "O 12 8 4 M 4 20 L 5.5 16 L 9 14 L 15 14 L 18.5 16 L 20 20";
			case "potion": return "M 9.5 3 L 14.5 3 M 10.5 3 L 10.5 9 L 6 16 L 6 19 L 8 21 L 16 21 L 18 19 L 18 16 L 13.5 9 L 13.5 3 M 7 15 L 17 15";
			case "scroll": return "M 6 4 L 18 4 L 18 20 L 6 20 L 6 4 M 9 8 L 15 8 M 9 12 L 15 12 M 9 16 L 13 16";
			case "search": return "O 10 10 6 M 14.5 14.5 L 20 20";
			case "star": return "M 12 3 L 14.6 9 L 21 9.5 L 16 13.8 L 17.6 20.2 L 12 16.7 L 6.4 20.2 L 8 13.8 L 3 9.5 L 9.4 9 L 12 3";
			case "sword": return "M 20 4 L 19 8 L 10 17 L 7 14 L 16 5 L 20 4 M 5 12 L 12 19 M 8 16 L 4 20";
			case "trophy": return "M 7 4 L 17 4 L 16.5 10 L 14 13 L 10 13 L 7.5 10 L 7 4 M 7 6 L 4 6 L 5 9.5 L 7.5 10 M 17 6 L 20 6 L 19 9.5 L 16.5 10 M 12 13 L 12 18 M 8 20 L 16 20 L 15 18 L 9 18 L 8 20";
		}
		return "";
	}

	static function drawIcon(mc:MovieClip, path:String, size:Number, color:Number):Void {
		var p:Array = path.split(" ");
		var k:Number = size / 24;
		var i:Number = 0;
		mc.lineStyle(1.6, color, 100);
		while (i < p.length) {
			var x:Number = Number(p[i + 1]) * k;
			var y:Number = Number(p[i + 2]) * k;
			if (p[i] == "O") {
				var rad:Number = Number(p[i + 3]) * k;
				mc.moveTo(x + rad, y);
				for (var a:Number = 1; a <= 24; a++) {
					mc.lineTo(x + rad * Math.cos(a * Math.PI / 12), y + rad * Math.sin(a * Math.PI / 12));
				}
				i += 4;
			} else {
				if (p[i] == "M") mc.moveTo(x, y);
				else mc.lineTo(x, y);
				i += 3;
			}
		}
	}

	// An add-on's icon: a built-in one, its own picture, or else the first letter of its name.
	static function badge(mc:MovieClip, icon:String, str:String, x:Number, y:Number, size:Number):Void {
		var b:MovieClip = child(mc, "badge");
		b._x = x;
		b._y = y;
		var path:String = iconPath(icon);
		if (path != "") {
			drawIcon(b, path, size, AETHER);
			return;
		}
		var letter:MovieClip = child(b, "letter");
		box(letter, 0, 0, size, size, AETHER, 100);
		box(letter, 1, 1, size - 2, size - 2, INK, 100);
		label(letter, "txt", str.charAt(0).toUpperCase(), 0, size / 2 - 14, size, 18, AETHER, BOLD, "center");
		if (icon.indexOf(".") > 0) {
			// The letter stays until the picture has loaded, and for good if it can't be.
			var pic:MovieClip = child(b, "pic");
			pic._visible = false;
			pic.loadMovie("../" + icon);
			b.size = size;
			b.tries = 0;
			b.onEnterFrame = function() {
				var p:MovieClip = this.pic;
				if (p._width > 1) {
					var scale:Number = 100 * this.size / Math.max(p._width, p._height);
					p._xscale = scale;
					p._yscale = scale;
					p._x = (this.size - p._width) / 2;
					p._y = (this.size - p._height) / 2;
					p._visible = true;
					this.letter._visible = false;
					delete this.onEnterFrame;
				} else if (++this.tries > 150) {
					delete this.onEnterFrame;
				}
			};
		}
	}

	// In game the mouse only notices text fields, not drawn shapes. An empty one makes the whole area work.
	static function hittable(mc:MovieClip, w:Number, h:Number):Void {
		mc.createTextField("hit", mc.getNextHighestDepth(), 0, 0, w, h);
		mc.hit.selectable = false;
	}

	static function button(mc:MovieClip, w:Number, h:Number, normal:Number, over:Number):Void {
		var bg:MovieClip = child(mc, "bg");
		box(bg, 0, 0, w, h, normal, 100);
		var lit:MovieClip = child(mc, "lit");
		box(lit, 0, 0, w, h, over, 100);
		lit._visible = false;
		hittable(mc, w, h);
		mc.onRollOver = function() { this.lit._visible = true; };
		mc.onRollOut = function() { this.lit._visible = false; };
		mc.onReleaseOutside = function() { this.lit._visible = false; };
	}

	static function clip(mc:MovieClip, name:String, x:Number, y:Number, w:Number, h:Number):Void {
		var mask:MovieClip = child(root, name);
		box(mask, x, y, w, h, 0, 100);
		mc.setMask(mask);
	}

	// ---- fixed parts

	static function makeHeader():Void {
		var head:MovieClip = child(root, "head");
		box(head, 0, 0, W, HEAD, PANEL, 100);
		box(head, 0, HEAD - 1, W, 1, LINE, 100);
		label(head, "title", "Aether Desk", 24, 12, 300, 20, AETHER, BOLD, "left");
		headButton(head, "Home", W - 292).onRelease = function() { AetherShell.showHome(); };
		headButton(head, "Settings", W - 196).onRelease = function() { AetherShell.showSettings(0); };
		headButton(head, "Close", W - 100).onRelease = function() {
			AetherShell.stopTyping(true);
			_global["skse"].CloseMenu("CustomMenu");
		};
	}

	static function headButton(head:MovieClip, name:String, x:Number):MovieClip {
		var b:MovieClip = child(head, "b" + name);
		b._x = x;
		b._y = 10;
		button(b, 88, 32, PANEL, HOVER);
		label(b, "txt", name, 0, 5, 88, 15, TEXT, FONT, "center");
		return b;
	}

	static function makeRail():Void {
		var back:MovieClip = child(root, "railBack");
		box(back, 0, HEAD, BAR, H - HEAD, PANEL, 100);
		box(back, BAR - 1, HEAD, 1, H - HEAD, LINE, 100);
		rail = child(root, "rail");
		rail._y = HEAD + 8;
		clip(rail, "railMask", 0, HEAD, BAR - 1, H - HEAD);
	}

	static function makeHome():Void {
		home = child(root, "home");
		label(home, "title", "Home", LEFT, 74, 600, 30, TEXT, BOLD, "left");
		label(home, "note", "Your installed add-ons", LEFT, 110, 600, 14, MUTED, FONT, "left");
		tiles = child(root, "tiles");
		tiles._x = LEFT;
		tiles._y = GRID_Y;
		clip(tiles, "tileMask", LEFT, GRID_Y, W - LEFT, H - GRID_Y - FOOT);
		empty = label(home, "empty", "No add-ons to show here yet.", LEFT, 160, 800, 16, MUTED, FONT, "left");
		empty._visible = false;
	}

	static function makeSettings():Void {
		settings = child(root, "settings");
		label(settings, "title", "Settings", LEFT, 74, 600, 30, TEXT, BOLD, "left");
		label(settings, "note", "", SET_X, 88, SET_W, 16, MUTED, FONT, "left");
		pages = child(root, "pages");
		pages._x = LEFT;
		pages._y = PAGE_Y;
		clip(pages, "pageMask", LEFT, PAGE_Y, SET_X - LEFT, H - PAGE_Y - FOOT);
		rows = child(root, "rows");
		rows._x = SET_X;
		rows._y = PAGE_Y;
		clip(rows, "rowMask", SET_X, PAGE_Y, SET_W, H - PAGE_Y - FOOT);
	}

	static function show(onSettings:Boolean):Void {
		stopTyping(true);
		if (capturing != null) {
			capturing = null;
			send("AetherDesk_KeyCapture", 0);
		}
		home._visible = !onSettings;
		tiles._visible = !onSettings;
		settings._visible = onSettings;
		pages._visible = onSettings;
		rows._visible = onSettings;
	}

	static function showHome():Void {
		show(false);
		page = -1;
	}

	// ---- add-ons

	static function clearApps():Void {
		var i:Number;
		for (i = 0; i < tileCount; i++) tiles["t" + i].removeMovieClip();
		for (i = 0; i < railCount; i++) rail["r" + i].removeMovieClip();
		for (i = 0; i < pageCount; i++) pages["p" + i].removeMovieClip();
		pageCount = 0;
		pages._y = PAGE_Y;
		addPage(0, "Aether Desk");
		tileCount = 0;
		railCount = 0;
		tiles._y = GRID_Y;
		rail._y = HEAD + 8;
		empty._visible = false;
	}

	static function addApp(id:Number, name:String, desc:String, icon:String, onHome:Boolean, onBar:Boolean, hasSettings:Boolean, hasEvent:Boolean):Void {
		var pageOnly:Boolean = hasSettings && !hasEvent;
		if (onHome) addTile(id, name, desc, icon, pageOnly);
		if (onBar) addRail(id, name, icon, pageOnly);
		if (hasSettings) addPage(id + 1, name);
	}

	// An add-on with settings and no event opens its settings page.
	static function openApp(mc:MovieClip):Void {
		if (mc.pageOnly) {
			showSettings(mc.appId + 1);
		} else {
			stopTyping(true);
			send("AetherDesk_AppClicked", mc.appId);
		}
	}

	static function appsReady():Void {
		empty._visible = tileCount == 0;
	}

	static function addTile(id:Number, name:String, desc:String, icon:String, pageOnly:Boolean):Void {
		var t:MovieClip = child(tiles, "t" + tileCount);
		t._x = (tileCount % COLS) * (TILE_W + GAP);
		t._y = Math.floor(tileCount / COLS) * (TILE_H + GAP);
		button(t, TILE_W, TILE_H, PANEL, HOVER);
		badge(t, icon, name, 16, 14, 36);
		label(t, "nm", name, 14, 56, TILE_W - 28, 17, TEXT, BOLD, "left");
		label(t, "ds", desc, 14, 82, TILE_W - 28, 13, MUTED, FONT, "left");
		t.appId = id;
		t.pageOnly = pageOnly;
		t.onRelease = function() { AetherShell.openApp(this); };
		tileCount++;
	}

	static function addRail(id:Number, name:String, icon:String, pageOnly:Boolean):Void {
		var r:MovieClip = child(rail, "r" + railCount);
		r._x = 6;
		r._y = railCount * ROW;
		button(r, BAR - 13, ROW - 6, PANEL, HOVER);
		badge(r, icon, name, 25, 5, 30);
		label(r, "nm", name, 0, 37, BAR - 13, 11, MUTED, FONT, "center");
		r.appId = id;
		r.pageOnly = pageOnly;
		r.onRelease = function() { AetherShell.openApp(this); };
		railCount++;
	}

	// ---- settings pages

	static function addPage(id:Number, name:String):Void {
		var p:MovieClip = child(pages, "p" + pageCount);
		p._y = pageCount * PAGE_ROW;
		button(p, 208, PAGE_ROW - 4, PANEL, HOVER);
		var mark:MovieClip = child(p, "mark");
		box(mark, 0, 0, 3, PAGE_ROW - 4, AETHER, 100);
		mark._visible = false;
		label(p, "nm", name, 14, 7, 186, 15, TEXT, FONT, "left");
		p.pageId = id;
		p.onRelease = function() { AetherShell.showSettings(this.pageId); };
		pageCount++;
	}

	static function showSettings(id:Number):Void {
		show(true);
		for (var i:Number = 0; i < rowCount; i++) rows["s" + i].removeMovieClip();
		rowCount = 0;
		rowsHigh = 0;
		rows._y = PAGE_Y;
		page = id;
		for (var n:Number = 0; n < pageCount; n++) pages["p" + n].mark._visible = pages["p" + n].pageId == id;
		settings.note.text = "Loading...";
		send("AetherDesk_PageWanted", id);
	}

	static function pageReady(id:Number):Void {
		if (id == page) settings.note.text = rowCount > 0 ? "" : "There are no settings here.";
	}

	// Ids are page * 1000 + place on the page, so answers for a page already left are ignored.
	static function addSetting(a:Array):Void {
		var id:Number = Number(a[0]);
		if (id != page * 1000 + rowCount) return;
		var s:MovieClip = child(rows, "s" + rowCount);
		s._y = rowsHigh;
		s.setId = id;
		s.kind = a[1].toLowerCase();
		a[2] = capital(a[2]);
		a[3] = capital(a[3]);
		s.lo = Number(a[5]);
		s.hi = Number(a[6]);
		s.step = Number(a[7]) > 0 ? Number(a[7]) : 1;
		s.options = new Array();
		for (var i:Number = 8; i < a.length; i++) s.options.push(capital(a[i]));
		rowCount++;
		if (s.kind == "heading") {
			label(s, "nm", a[2], 0, 12, SET_W, 18, AETHER, BOLD, "left");
			rowsHigh += 46;
			return;
		}
		var textW:Number = SET_W - CTL_W - 48;
		box(s, 0, 0, SET_W, 58, PANEL, 100);
		label(s, "nm", a[2], 16, a[3] == "" ? 16 : 7, textW, 16, TEXT, BOLD, "left");
		label(s, "hp", a[3], 16, 31, textW, 13, MUTED, FONT, "left");
		rowsHigh += 64;
		var c:MovieClip = child(s, "ctl");
		c._x = SET_W - CTL_W - 16;
		c._y = 13;
		s.val = a[4];
		if (s.kind == "switch") makeSwitch(s, c);
		else if (s.kind == "number") makeNumber(s, c);
		else if (s.kind == "text") makeText(s, c);
		else if (s.kind == "list") makeList(s, c);
		else if (s.kind == "key") makeKey(s, c);
		else if (s.kind == "button") makeButton(s, c, capital(a[4]));
		else label(c, "bad", "Not a setting type Aether Desk knows", 0, 6, CTL_W, 13, MUTED, FONT, "right");
		refresh(s);
	}

	static function smallButton(c:MovieClip, name:String, txt:String, x:Number, w:Number):MovieClip {
		var b:MovieClip = child(c, name);
		b._x = x;
		button(b, w, 32, HOVER, LINE);
		label(b, "txt", txt, 0, 5, w, 15, TEXT, FONT, "center");
		b.row = c._parent;
		return b;
	}

	static function makeSwitch(s:MovieClip, c:MovieClip):Void {
		var b:MovieClip = smallButton(c, "b", "", CTL_W - 72, 72);
		b.onRelease = function() { AetherShell.change(this.row, this.row.val == "1" ? "0" : "1"); };
	}

	static function makeNumber(s:MovieClip, c:MovieClip):Void {
		smallButton(c, "less", "-", 0, 28).onRelease = function() { AetherShell.nudge(this.row, -1); };
		smallButton(c, "more", "+", TRACK + 52, 28).onRelease = function() { AetherShell.nudge(this.row, 1); };
		var t:MovieClip = child(c, "track");
		t._x = 40;
		box(t, 0, 0, TRACK, 32, PANEL, 100);
		box(t, 0, 14, TRACK, 4, LINE, 100);
		var fill:MovieClip = child(t, "fill");
		box(fill, 0, 14, TRACK, 4, AETHER, 100);
		var knob:MovieClip = child(t, "knob");
		box(knob, -5, 6, 10, 20, TEXT, 100);
		hittable(t, TRACK, 32);
		t.row = s;
		t.onPress = function() { AetherShell.dragging = this.row; AetherShell.dragMove(); };
		t.onRelease = function() { AetherShell.dragEnd(); };
		t.onReleaseOutside = t.onRelease;
		label(c, "num", "", CTL_W - 74, 5, 74, 15, TEXT, FONT, "right");
	}

	static function makeText(s:MovieClip, c:MovieClip):Void {
		smallButton(c, "b", "", 0, CTL_W).onRelease = function() { AetherShell.startTyping(this.row); };
		c.createTextField("field", c.getNextHighestDepth(), 10, 5, CTL_W - 20, 25);
		var tf:TextField = c.field;
		var fmt:TextFormat = new TextFormat();
		fmt.font = FONT;
		fmt.size = 15;
		fmt.color = TEXT;
		tf.setNewTextFormat(fmt);
		tf.selectable = false;
		tf.maxChars = 200;
		var line:MovieClip = child(c, "line");
		box(line, 0, 30, CTL_W, 2, AETHER, 100);
		line._visible = false;
	}

	static function makeList(s:MovieClip, c:MovieClip):Void {
		smallButton(c, "less", "<", 0, 32).onRelease = function() { AetherShell.turn(this.row, -1); };
		smallButton(c, "more", ">", CTL_W - 32, 32).onRelease = function() { AetherShell.turn(this.row, 1); };
		label(c, "num", "", 36, 5, CTL_W - 72, 15, TEXT, FONT, "center");
	}

	static function makeKey(s:MovieClip, c:MovieClip):Void {
		smallButton(c, "b", "", CTL_W - 160, 160).onRelease = function() { AetherShell.startCapture(this.row); };
	}

	static function makeButton(s:MovieClip, c:MovieClip, txt:String):Void {
		smallButton(c, "b", txt, CTL_W - 160, 160).onRelease = function() {
			AetherShell.stopTyping(true);
			AetherShell.sendText("AetherDesk_SettingSet", "", this.row.setId);
		};
	}

	// Draws a row's current value.
	static function refresh(s:MovieClip):Void {
		var c:MovieClip = s.ctl;
		if (s.kind == "switch") {
			c.b.txt.text = s.val == "1" ? "On" : "Off";
			c.b.txt.textColor = s.val == "1" ? AETHER : MUTED;
		} else if (s.kind == "number") {
			var v:Number = Number(s.val);
			var part:Number = s.hi > s.lo ? Math.max(0, Math.min(1, (v - s.lo) / (s.hi - s.lo))) : 0;
			c.track.fill._xscale = part * 100;
			c.track.knob._x = part * TRACK;
			c.num.text = tidy(v, s.step);
		} else if (s.kind == "text") {
			c.field.text = s.val;
		} else if (s.kind == "list") {
			var o:String = s.options[Number(s.val)];
			c.num.text = o == undefined ? "" : o;
		} else if (s.kind == "key") {
			c.b.txt.text = keyName(Number(s.val));
		}
	}

	static function change(s:MovieClip, value:String):Void {
		if (typing != s) stopTyping(true);
		s.val = value;
		refresh(s);
		sendText("AetherDesk_SettingSet", value, s.setId);
	}

	// The scripts send a value back when they did not accept the one chosen.
	static function setValue(id:Number, value:String):Void {
		if (Math.floor(id / 1000) != page) return;
		var s:MovieClip = rows["s" + (id % 1000)];
		if (s == undefined) return;
		s.val = value;
		refresh(s);
	}

	// Rounds to the setting's step and drops stray digits such as 0.30000000000000004.
	static function snap(s:MovieClip, v:Number):Number {
		v = s.lo + Math.round((v - s.lo) / s.step) * s.step;
		return Math.max(s.lo, Math.min(s.hi, v));
	}

	static function tidy(v:Number, step:Number):String {
		var places:Number = 0;
		while (places < 4 && Math.abs(step - Math.round(step)) > 0.0001) {
			step *= 10;
			places++;
		}
		var k:Number = Math.pow(10, places);
		return String(Math.round(v * k) / k);
	}

	static function nudge(s:MovieClip, way:Number):Void {
		var v:Number = snap(s, Number(s.val) + way * s.step);
		if (tidy(v, s.step) != tidy(Number(s.val), s.step)) change(s, tidy(v, s.step));
	}

	static function turn(s:MovieClip, way:Number):Void {
		var n:Number = s.options.length;
		if (n > 0) change(s, String((Number(s.val) + way + n) % n));
	}

	static function dragMove():Void {
		if (dragging == null) return;
		var part:Number = Math.max(0, Math.min(1, dragging.ctl.track._xmouse / TRACK));
		dragging.val = tidy(snap(dragging, dragging.lo + part * (dragging.hi - dragging.lo)), dragging.step);
		refresh(dragging);
	}

	static function dragEnd():Void {
		var s:MovieClip = dragging;
		dragging = null;
		if (s != null) change(s, s.val);
	}

	static function startTyping(s:MovieClip):Void {
		if (typing == s) return;
		stopTyping(true);
		typing = s;
		_global["skse"].AllowTextInput(true);
		var tf:TextField = s.ctl.field;
		s.ctl.line._visible = true;
		tf.type = "input";
		tf.selectable = true;
		Selection.setFocus(tf);
		Selection.setSelection(tf.text.length, tf.text.length);
	}

	static function stopTyping(keep:Boolean):Void {
		if (typing == null) return;
		var s:MovieClip = typing;
		var tf:TextField = s.ctl.field;
		typing = null;
		_global["skse"].AllowTextInput(false);
		s.ctl.line._visible = false;
		tf.type = "dynamic";
		tf.selectable = false;
		Selection.setFocus(null);
		if (keep && tf.text != s.val) change(s, tf.text);
		else refresh(s);
	}

	static function startCapture(s:MovieClip):Void {
		if (capturing != null) return;
		stopTyping(true);
		capturing = s;
		s.ctl.b.txt.text = "Press a key...";
		send("AetherDesk_KeyCapture", 1);
		_global["skse"].StartRemapMode(root);
	}

	// Esc cancels. The left and right mouse buttons (256, 257) would make the desk unusable.
	static function captured(code:Number):Void {
		var s:MovieClip = capturing;
		if (s == null) return;
		capturing = null;
		send("AetherDesk_KeyCapture", 0);
		if (code > 1 && code != 256 && code != 257) change(s, String(code));
		else refresh(s);
	}

	// DirectX scan codes, then SKSE's own numbers for the mouse and controller.
	static function keyName(code:Number):String {
		var names:Array = ("None,Esc,1,2,3,4,5,6,7,8,9,0,-,=,Backspace,Tab,Q,W,E,R,T,Y,U,I,O,P,[,],Enter,Left Ctrl,"
			+ "A,S,D,F,G,H,J,K,L,;,',`,Left Shift,\\,Z,X,C,V,B,N,M,Comma,.,/,Right Shift,Num *,Left Alt,Space,"
			+ "Caps Lock,F1,F2,F3,F4,F5,F6,F7,F8,F9,F10,Num Lock,Scroll Lock,Num 7,Num 8,Num 9,Num -,Num 4,Num 5,"
			+ "Num 6,Num +,Num 1,Num 2,Num 3,Num 0,Num .").split(",");
		if (code < names.length) return names[code];
		switch (code) {
			case 87: return "F11";
			case 88: return "F12";
			case 156: return "Num Enter";
			case 157: return "Right Ctrl";
			case 181: return "Num /";
			case 184: return "Right Alt";
			case 199: return "Home";
			case 200: return "Up";
			case 201: return "Page Up";
			case 203: return "Left";
			case 205: return "Right";
			case 207: return "End";
			case 208: return "Down";
			case 209: return "Page Down";
			case 210: return "Insert";
			case 211: return "Delete";
			case 264: return "Wheel Up";
			case 265: return "Wheel Down";
		}
		if (code >= 256 && code < 264) return "Mouse " + (code - 255);
		if (code >= 266) return "Controller " + (code - 265);
		return "Key " + code;
	}

	static function scroll(delta:Number):Void {
		var step:Number = delta > 0 ? 44 : -44;
		if (root._xmouse < BAR) {
			rail._y = slide(rail._y + step, HEAD + 8, railCount * ROW, H - HEAD - 16);
		} else if (settings._visible) {
			if (root._xmouse < SET_X) pages._y = slide(pages._y + step, PAGE_Y, pageCount * PAGE_ROW, H - PAGE_Y - FOOT);
			else rows._y = slide(rows._y + step, PAGE_Y, rowsHigh, H - PAGE_Y - FOOT);
		} else {
			tiles._y = slide(tiles._y + step, GRID_Y, Math.ceil(tileCount / COLS) * (TILE_H + GAP), H - GRID_Y - FOOT);
		}
	}

	static function slide(y:Number, top:Number, content:Number, view:Number):Number {
		var lowest:Number = Math.min(top, top + view - content);
		return Math.max(lowest, Math.min(top, y));
	}
}
