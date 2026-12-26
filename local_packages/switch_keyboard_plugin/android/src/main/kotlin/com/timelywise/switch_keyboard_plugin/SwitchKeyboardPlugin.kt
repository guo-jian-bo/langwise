package com.timelywise.switch_keyboard_plugin

import androidx.annotation.NonNull
import android.app.Activity
import android.content.Context
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.text.InputType
import android.widget.TextView

import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/** SwitchKeyboardPlugin */
class SwitchKeyboardPlugin: FlutterPlugin, MethodCallHandler, ActivityAware {
  /// The MethodChannel that will the communication between Flutter and native Android
  ///
  /// This local reference serves to register the plugin with the Flutter Engine and unregister it
  /// when the Flutter Engine is detached from the Activity
  private lateinit var channel : MethodChannel
  private var activity: Activity? = null

  override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
    channel = MethodChannel(flutterPluginBinding.binaryMessenger, "switch_keyboard_plugin")
    channel.setMethodCallHandler(this)
  }

  override fun onMethodCall(call: MethodCall, result: Result) {
    if (call.method == "switchKeyboard") {
        val args = call.arguments as? Map<*, *>
        val language = args?.get("language") as? String
        if (language == null) {
            result.error("BAD_ARGS", "Missing language", null)
            return
        }
        if (language == "english") {
            val ok = forceAsciiForCurrentFocus()
            result.success(ok)
        } else {
            result.error("UNSUPPORTED", "Unsupported language", null)
        }
    } else {
        result.notImplemented()
    }
  }

  private fun forceAsciiForCurrentFocus(): Boolean {
    val act = activity ?: return false
    val focused = act.currentFocus
    if (focused is TextView) {
      focused.imeOptions = focused.imeOptions or EditorInfo.IME_FLAG_FORCE_ASCII
      focused.inputType = InputType.TYPE_CLASS_TEXT or
        InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD or
        InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
      focused.requestFocus()
      val imm = act.getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager
      imm?.showSoftInput(focused, InputMethodManager.SHOW_IMPLICIT)
      return true
    }
    return false
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    channel.setMethodCallHandler(null)
  }

  // ActivityAware
  override fun onAttachedToActivity(binding: ActivityPluginBinding) {
    activity = binding.activity
  }

  override fun onDetachedFromActivityForConfigChanges() {
    activity = null
  }

  override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
    activity = binding.activity
  }

  override fun onDetachedFromActivity() {
    activity = null
  }
}
