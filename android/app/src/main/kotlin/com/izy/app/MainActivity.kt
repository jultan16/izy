package com.izy.app

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
 private val channelName = "izy.overlay"
 private var pendingMemoryId: String? = null

 override fun onCreate(savedInstanceState: Bundle?) {
  super.onCreate(savedInstanceState)
  pendingMemoryId = intent.getStringExtra("memoryId")
 }

 override fun onNewIntent(intent: Intent) {
  super.onNewIntent(intent)
  setIntent(intent)
  pendingMemoryId = intent.getStringExtra("memoryId")
  pendingMemoryId?.let {
   flutterEngine?.dartExecutor?.binaryMessenger?.let { messenger ->
    MethodChannel(messenger, channelName).invokeMethod("openMemory", it)
   }
  }
 }

 override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
  super.configureFlutterEngine(flutterEngine)
  MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
   .setMethodCallHandler { call, result ->
    when (call.method) {
     "getPendingMemoryId" -> {
      result.success(pendingMemoryId)
      pendingMemoryId = null
     }
     "requestOverlayPermission" -> {
      if (!Settings.canDrawOverlays(this))
       startActivity(Intent(
        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
        Uri.parse("package:$packageName")))
      result.success(true)
     }
     "scheduleBubble" -> {
      BubbleAlarmReceiver.schedule(
       this,
       call.argument<String>("id")!!,
       call.argument<String>("type")!!,
       call.argument<String>("content") ?: "",
       call.argument<Long>("due")!!,
       call.argument<Long>("interval") ?: 0L,
       call.argument<Long>("endAt") ?: 0L)
      result.success(true)
     }
     "showBubble" -> {
      show(
       call.argument<String>("id")!!,
       call.argument<String>("type")!!,
       call.argument<String>("content") ?: "")
      result.success(true)
     }
     "stopBubble" -> {
      BubbleAlarmReceiver.cancel(this, call.argument<String>("id")!!)
      result.success(true)
     }
     else -> result.notImplemented()
    }
   }
  pendingMemoryId?.let {
   MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
    .invokeMethod("openMemory", it)
   pendingMemoryId = null
  }
 }

 private fun show(id: String, type: String, content: String) {
  val service = Intent(this, OverlayService::class.java)
   .putExtra("id", id)
   .putExtra("type", type)
   .putExtra("content", content)
  if (android.os.Build.VERSION.SDK_INT >= 26)
   startForegroundService(service)
  else
   startService(service)
 }
}
