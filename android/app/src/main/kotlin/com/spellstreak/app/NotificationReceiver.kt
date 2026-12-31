package com.spellstreak.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

class NotificationReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val type = intent.getStringExtra("type") ?: "Daily practice"
        val title = when (type) {
            "Unfinished challenge" -> "Daily challenge"
            "Keep your streak" -> "Keep your streak"
            else -> "Daily practice"
        }
        val body = when (type) {
            "Unfinished challenge" ->
                "Your daily spelling challenge is still waiting."
            "Keep your streak" ->
                "A little practice can keep your streak going."
            else ->
                "Time for a short spelling practice."
        }
        createChannel(context)
        val notification = NotificationCompat.Builder(
            context,
            "spellstreak.reminders",
        )
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .build()
        NotificationManagerCompat.from(context).notify(
            System.currentTimeMillis().toInt(),
            notification,
        )
    }

    private fun createChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            "spellstreak.reminders",
            "SpellStreak reminders",
            NotificationManager.IMPORTANCE_DEFAULT,
        )
        channel.description = "Child-safe learning reminders"
        manager.createNotificationChannel(channel)
    }
}
