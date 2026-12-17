package com.izy.app

import android.app.Service
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.MotionEvent
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.TextView

class OverlayService : Service() {
    private var window: WindowManager? = null
    private var bubble: FrameLayout? = null
    private var startX = 0f; private var startY = 0f; private var originX = 0; private var originY = 0
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val channelId = "izy_bubbles"
        val manager = getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if (android.os.Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(NotificationChannel(channelId, "Bulles izy", NotificationManager.IMPORTANCE_LOW))
        val notification = Notification.Builder(this, channelId).setContentTitle("izy").setContentText("Une bulle de mémorisation est active").setSmallIcon(android.R.drawable.ic_dialog_info).build()
        startForeground(7, notification)
        val id = intent?.getStringExtra("id") ?: return START_NOT_STICKY
        val type = intent.getStringExtra("type") ?: "text"
        val content = intent.getStringExtra("content") ?: ""
        if (Settings.canDrawOverlays(this)) show(id, type, content)
        return START_STICKY
    }
    private fun show(id: String, type: String, content: String) {
        remove(); window = getSystemService(WINDOW_SERVICE) as WindowManager
        val size = (76 * resources.displayMetrics.density).toInt()
        val frame = FrameLayout(this)
        val label = TextView(this)
        label.gravity = Gravity.CENTER
        label.text = when (type) { "text" -> "abc"; "audio" -> "♫"; "video" -> "▶"; else -> "☀" }
        label.setTextColor(Color.WHITE); label.textSize = if (type == "text") 20f else 28f
        label.typeface = android.graphics.Typeface.DEFAULT_BOLD
        if (type == "text") label.setTypeface(label.typeface, android.graphics.Typeface.ITALIC)
        val bg = GradientDrawable(); bg.shape = GradientDrawable.OVAL; bg.setColor(when (type) { "text" -> Color.rgb(23,105,255); "audio" -> Color.BLACK; "video" -> Color.rgb(109,53,232); else -> Color.rgb(243,174,101) }); bg.setStroke(4, Color.WHITE); label.background = bg
        frame.addView(label, FrameLayout.LayoutParams(size, size))
        val params = WindowManager.LayoutParams(size, size, WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY, WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE, PixelFormat.TRANSLUCENT); params.gravity = Gravity.TOP or Gravity.START; params.x = 40; params.y = 240
        label.setOnTouchListener { _, event -> when (event.action) { MotionEvent.ACTION_DOWN -> { startX=event.rawX; startY=event.rawY; originX=params.x; originY=params.y; true }; MotionEvent.ACTION_MOVE -> { params.x=originX+(event.rawX-startX).toInt(); params.y=originY+(event.rawY-startY).toInt(); window?.updateViewLayout(frame, params); true }; MotionEvent.ACTION_UP -> { if (kotlin.math.abs(event.rawX-startX)+kotlin.math.abs(event.rawY-startY)<14) { val launch=Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP).putExtra("memoryId", id); startActivity(launch); remove() }; true }; else -> true } }
        window?.addView(frame, params); bubble = frame
    }
    private fun remove() { bubble?.let { try { window?.removeView(it) } catch (_: Exception) {} }; bubble = null }
    override fun onDestroy() { remove(); super.onDestroy() }
    override fun onBind(intent: Intent?): IBinder? = null
}
