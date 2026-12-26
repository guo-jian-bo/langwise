package com.langwise.login_module


import android.app.UiModeManager
import android.content.Context
import android.content.Context.UI_MODE_SERVICE
import android.content.res.Configuration
import android.util.DisplayMetrics
import android.util.Log
import android.view.WindowManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import kotlin.math.sqrt

/** LoginModulePlugin */
class LoginModulePlugin: FlutterPlugin, MethodCallHandler {
  /// The MethodChannel that will the communication between Flutter and native Android
  ///
  /// This local reference serves to register the plugin with the Flutter Engine and unregister it
  /// when the Flutter Engine is detached from the Activity
  private lateinit var channel : MethodChannel
  private lateinit var context:Context
  override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
    context = flutterPluginBinding.applicationContext
    channel = MethodChannel(flutterPluginBinding.binaryMessenger, "lib.login")
    channel.setMethodCallHandler(this)
  }



  override fun onMethodCall(call: MethodCall, result: Result) {

    if (call.method == "getPlatformVersion") {
      result.success("Android ${android.os.Build.VERSION.RELEASE}")
    }else if (call.method == "getDeviceInfo"){
//      val uiModeManager = context.getSystemService(UI_MODE_SERVICE) as UiModeManager
//      uiModeManager.currentModeType

      val map = mapOf<String?,Any?>("model" to Util.getStringOfRoConfig("ro.product.ntt.mode",""),
                      "type" to (isPad(context) || isTablet(context)))
      result.success(map)
    } else if (call.method == "getProductName"){
      result.success(Util.getStringOfRoConfig("ro.product.product.model",""))
    }else {
      result.notImplemented()
    }
  }

  private fun isTablet(context : Context) : Boolean {
    val ret = context.resources.configuration.screenLayout and Configuration.SCREENLAYOUT_SIZE_MASK>=Configuration.SCREENLAYOUT_SIZE_LARGE
    Log.e("LibLogin","isTablet = $ret");
    return ret
  }

  /**
   * 判断是否为平板
   */
  private fun isPad(context : Context) : Boolean {
    var result = false
    val wm = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    val display = wm.defaultDisplay
    val dm = DisplayMetrics()
    display.getMetrics(dm)
    val x = Math.pow((dm.widthPixels/dm.xdpi).toDouble(), 2.0)
    val y = Math.pow((dm.heightPixels/dm.ydpi).toDouble(), 2.0)
    // 屏幕尺寸
    val screenInches = sqrt(x+y)
    // 大于7尺寸则为Pad
    if (screenInches>=7.0) {
      result = true
    }
    Log.e("LibLogin","isPad = ${result}")
    return result
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    channel.setMethodCallHandler(null)
  }
}
