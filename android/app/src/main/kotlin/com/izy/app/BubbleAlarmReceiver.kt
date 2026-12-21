package com.izy.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class BubbleAlarmReceiver : BroadcastReceiver() {
 override fun onReceive(context: Context, intent: Intent) {
  val service = Intent(context, OverlayService::class.java).apply {
   putExtras(intent)
  }
  if (android.os.Build.VERSION.SDK_INT >= 26)
   context.startForegroundService(service)
  else
   context.startService(service)

  val id = intent.getStringExtra("id") ?: return
  val type = intent.getStringExtra("type") ?: "text"
  val content = intent.getStringExtra("content") ?: ""
  val interval = intent.getLongExtra("interval", 0L)
  val endAt = intent.getLongExtra("endAt", 0L)
  if (interval > 0) {
   val next = System.currentTimeMillis() + interval
   if (next <= endAt) schedule(context, id, type, content, next, interval, endAt)
  }
 }

 companion object {
  fun schedule(context: Context, id: String, type: String, content: String,
               due: Long, interval: Long, endAt: Long) {
   val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
   val intent = Intent(context, BubbleAlarmReceiver::class.java).apply {
    putExtra("id", id)
    putExtra("type", type)
    putExtra("content", content)
    putExtra("interval", interval)
    putExtra("endAt", endAt)
   }
   val pi = PendingIntent.getBroadcast(
    context, id.hashCode(), intent,
    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
   if (android.os.Build.VERSION.SDK_INT < 31 || alarm.canScheduleExactAlarms())
    alarm.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, pi)
   else
    alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, due, pi)
  }

  fun cancel(context: Context, id: String) {
   val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
   val intent = Intent(context, BubbleAlarmReceiver::class.java)
   val pi = PendingIntent.getBroadcast(
    context, id.hashCode(), intent,
    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
   alarm.cancel(pi)
  }
 }
}
