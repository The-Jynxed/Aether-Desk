// The desktop window: header, side bar, Home. Everything is drawn in code, so there is no .fla.
// scripts/Source/AED_Apps.psc calls the _root functions set up in main().
// Papyrus can change the letter case of common strings, hence the unusual "aed" names.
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

	static function main(mc:MovieClip):Void {
		root = mc;
		Stage.scaleMode = "showAll";
		box(root, -W, -H, W * 3, H * 3, INK, 94);

		makeRail();
		makeHome();
		makeHeader();

		root.aedClearApps = function() { AetherShell.clearApps(); };
		root.aedAddApp = function(id:String, name:String, desc:String, icon:String, home:String, bar:String) {
			AetherShell.addApp(Number(id), name, desc, home != "0", bar != "0");
		};
		root.aedAppsReady = function() { AetherShell.appsReady(); };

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

	// A square with the add-on's first letter. Stands in for icons for now.
	static function badge(mc:MovieClip, str:String, x:Number, y:Number, size:Number):Void {
		var b:MovieClip = child(mc, "badge");
		box(b, x, y, size, size, AETHER, 100);
		box(b, x + 1, y + 1, size - 2, size - 2, INK, 100);
		label(mc, "letter", str.charAt(0).toUpperCase(), x, y + size / 2 - 14, size, 18, AETHER, BOLD, "center");
	}

	static function button(mc:MovieClip, w:Number, h:Number, normal:Number, over:Number):Void {
		var bg:MovieClip = child(mc, "bg");
		box(bg, 0, 0, w, h, normal, 100);
		var lit:MovieClip = child(mc, "lit");
		box(lit, 0, 0, w, h, over, 100);
		lit._visible = false;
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
		var close:MovieClip = child(head, "close");
		close._x = W - 100;
		close._y = 10;
		button(close, 80, 32, PANEL, HOVER);
		label(close, "txt", "Close", 0, 5, 80, 15, TEXT, FONT, "center");
		close.onRelease = function() { _global["skse"].CloseMenu("CustomMenu"); };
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
		var home:MovieClip = child(root, "home");
		label(home, "title", "Home", LEFT, 74, 600, 30, TEXT, BOLD, "left");
		label(home, "note", "Your installed add-ons", LEFT, 110, 600, 14, MUTED, FONT, "left");
		tiles = child(root, "tiles");
		tiles._x = LEFT;
		tiles._y = GRID_Y;
		clip(tiles, "tileMask", LEFT, GRID_Y, W - LEFT, H - GRID_Y - FOOT);
		empty = label(home, "empty", "No add-ons to show here yet.", LEFT, 160, 800, 16, MUTED, FONT, "left");
		empty._visible = false;
	}

	// ---- add-ons

	static function clearApps():Void {
		var i:Number;
		for (i = 0; i < tileCount; i++) tiles["t" + i].removeMovieClip();
		for (i = 0; i < railCount; i++) rail["r" + i].removeMovieClip();
		tileCount = 0;
		railCount = 0;
		tiles._y = GRID_Y;
		rail._y = HEAD + 8;
		empty._visible = false;
	}

	static function addApp(id:Number, name:String, desc:String, onHome:Boolean, onBar:Boolean):Void {
		if (onHome) addTile(id, name, desc);
		if (onBar) addRail(id, name);
	}

	static function appsReady():Void {
		empty._visible = tileCount == 0;
	}

	static function addTile(id:Number, name:String, desc:String):Void {
		var t:MovieClip = child(tiles, "t" + tileCount);
		t._x = (tileCount % COLS) * (TILE_W + GAP);
		t._y = Math.floor(tileCount / COLS) * (TILE_H + GAP);
		button(t, TILE_W, TILE_H, PANEL, HOVER);
		badge(t, name, 16, 14, 36);
		label(t, "nm", name, 14, 56, TILE_W - 28, 17, TEXT, BOLD, "left");
		label(t, "ds", desc, 14, 82, TILE_W - 28, 13, MUTED, FONT, "left");
		t.appId = id;
		t.onRelease = function() { AetherShell.send("AetherDesk_AppClicked", this.appId); };
		tileCount++;
	}

	static function addRail(id:Number, name:String):Void {
		var r:MovieClip = child(rail, "r" + railCount);
		r._x = 6;
		r._y = railCount * ROW;
		button(r, BAR - 13, ROW - 6, PANEL, HOVER);
		badge(r, name, 25, 5, 30);
		label(r, "nm", name, 0, 37, BAR - 13, 11, MUTED, FONT, "center");
		r.appId = id;
		r.onRelease = function() { AetherShell.send("AetherDesk_AppClicked", this.appId); };
		railCount++;
	}

	static function scroll(delta:Number):Void {
		var step:Number = delta > 0 ? 44 : -44;
		if (root._xmouse < BAR) {
			rail._y = slide(rail._y + step, HEAD + 8, railCount * ROW, H - HEAD - 16);
		} else {
			tiles._y = slide(tiles._y + step, GRID_Y, Math.ceil(tileCount / COLS) * (TILE_H + GAP), H - GRID_Y - FOOT);
		}
	}

	static function slide(y:Number, top:Number, content:Number, view:Number):Number {
		var lowest:Number = Math.min(top, top + view - content);
		return Math.max(lowest, Math.min(top, y));
	}
}
