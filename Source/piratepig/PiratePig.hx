package piratepig;


import openfl.display.Bitmap;
import openfl.display.BitmapData;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.system.Capabilities;
import openfl.Assets;
import openfl.Lib;

#if (android || ios)
import extension.admob.*;
#end


class PiratePig extends Sprite {
	
	// Replace these with your real AdMob ad unit IDs once you create them in the AdMob console.
	// The IDs below are Google's official test ad unit IDs — safe to use during development.
	#if android
	private static final BANNER_ID:String = "ca-app-pub-3940256099942544/6300978111";
	private static final INTERSTITIAL_ID:String = "ca-app-pub-3940256099942544/1033173712";
	#elseif ios
	private static final BANNER_ID:String = "/21775744923/example/fixed-size-banner";
	private static final INTERSTITIAL_ID:String = "/21775744923/example/interstitial";
	#end

	private var Background:Bitmap;
	private var Footer:Bitmap;
	private var Game:PiratePigGame; 
	
	
	public function new () {
		
		super ();
		
		initialize ();
		construct ();
		
		resize (stage.stageWidth, stage.stageHeight);
		stage.addEventListener (Event.RESIZE, stage_onResize);

		#if (android || ios)
		initAdMob();
		#end
		
	}
	
	
	private function construct ():Void {
		
		Footer.smoothing = true;
		
		addChild (Background);
		addChild (Footer);
		addChild (Game);
		
	}
	
	
	private function initialize ():Void {
		
		Background = new Bitmap (Assets.getBitmapData ("images/background_tile.png"));
		Footer = new Bitmap (Assets.getBitmapData ("images/center_bottom.png"));
		Game = new PiratePigGame ();
		
	}
	
	
	private function resize (newWidth:Int, newHeight:Int):Void {
		
		Background.width = newWidth;
		Background.height = newHeight;
		
		Game.resize (newWidth, newHeight);
		
		Footer.scaleX = Game.currentScale;
		Footer.scaleY = Game.currentScale;
		Footer.x = newWidth / 2 - Footer.width / 2;
		Footer.y = newHeight - Footer.height;
		
	}
	
	
	private function stage_onResize (event:Event):Void {
		
		resize (stage.stageWidth, stage.stageHeight);
		
	}


	#if (android || ios)
	private function initAdMob():Void {

		Admob.setCallback(function(event:String, message:String):Void {
			switch (event) {
				case AdmobEvent.INIT_OK:
					// Show a banner at the bottom on startup
					Admob.showBanner(BANNER_ID, AdmobBannerSize.ADAPTIVE, AdmobBannerAlign.BOTTOM);
				case AdmobEvent.INTERSTITIAL_LOADED:
					Admob.showInterstitial();
				default:
					// ignore other events
			}
		});

		// Pass true to enable test mode — set to false (or remove) when releasing to production
		Admob.init(true);

	}

	/**
	 * Call this to show an interstitial ad between rounds.
	 * It loads the ad, and the callback above will show it once ready.
	 */
	public function showInterstitialAd():Void {
		Admob.loadInterstitial(INTERSTITIAL_ID);
	}
	#end


}
