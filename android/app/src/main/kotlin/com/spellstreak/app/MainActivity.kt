package com.spellstreak.app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Calendar

class MainActivity : FlutterActivity() {
    private val channel = "spellstreak.notifications"
    private var permissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        createChannel()
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channel,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPermission" -> requestPermission(result)
                "sync" -> {
                    val preferences = call.arguments as? Map<*, *>
                    sync(preferences)
                    result.success(null)
                }
                "setUnfinishedChallenge" -> {
                    val args = call.arguments as? Map<*, *>
                    val unfinished = args?.get("unfinished") as? Boolean ?: false
                    setUnfinished(unfinished)
                    result.success(null)
                }
                "showAchievement" -> {
                    showNotification(
                        "New achievement",
                        "A new learning achievement is ready to view.",
                    )
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun requestPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(true)
            return
        }
        if (ContextCompat.checkSelfPermission(
                this,
                android.Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        ) {
            result.success(true)
            return
        }
        permissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(android.Manifest.permission.POST_NOTIFICATIONS),
            9101,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != 9101) return
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        permissionResult?.success(granted)
        permissionResult = null
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java)
        val channel = NotificationChannel(
            "spellstreak.reminders",
            "SpellStreak reminders",
            NotificationManager.IMPORTANCE_DEFAULT,
        )
        channel.description = "Child-safe learning reminders"
        manager.createNotificationChannel(channel)
    }

    private fun sync(preferences: Map<*, *>?) {
        val daily = preferences?.get("dailyPractice") as? Boolean ?: false
        val unfinished = preferences?.get("unfinishedChallenge") as? Boolean ?: false
        val streak = preferences?.get("streak") as? Boolean ?: false
        val achievement = preferences?.get("achievement") as? Boolean ?: false
        val prefs = getSharedPreferences("spellstreak_notifications", Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean("daily", daily)
            .putBoolean("unfinished", unfinished)
            .putBoolean("streak", streak)
            .putBoolean("achievement", achievement)
            .apply()
        if (daily) schedule(1001, 16, 0, "Daily practice")
        else cancel(1001)
        if (unfinished && prefs.getBoolean("unfinishedOpen", false))
            schedule(1002, 19, 0, "Unfinished challenge")
        else cancel(1002)
        if (streak) schedule(1003, 20, 0, "Keep your streak")
        else cancel(1003)
    }

    private fun setUnfinished(unfinished: Boolean) {
        val prefs = getSharedPreferences("spellstreak_notifications", Context.MODE_PRIVATE)
        prefs.edit().putBoolean("unfinishedOpen", unfinished).apply()
        if (unfinished && prefs.getBoolean("unfinished", false)) {
            schedule(1002, 19, 0, "Unfinished challenge")
        } else {
            cancel(1002)
        }
    }

    private fun schedule(id: Int, hour: Int, minute: Int, type: String) {
        val calendar = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            if (before(Calendar.getInstance())) add(Calendar.DAY_OF_MONTH, 1)
        }
        val intent = Intent(this, NotificationReceiver::class.java).apply {
            putExtra("type", type)
        }
        val pending = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val alarm = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarm.setInexactRepeating(
            AlarmManager.RTC_WAKEUP,
            calendar.timeInMillis,
            AlarmManager.INTERVAL_DAY,
            pending,
        )
    }

    private fun cancel(id: Int) {
        val intent = Intent(this, NotificationReceiver::class.java)
        val pending = PendingIntent.getBroadcast(
            this,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val alarm = getSystemService(Context.ALARM_SERVICE) as AlarmManager
        alarm.cancel(pending)
    }

    private fun showNotification(title: String, body: String) {
        val prefs = getSharedPreferences("spellstreak_notifications", Context.MODE_PRIVATE)
        if (title == "New achievement" && !prefs.getBoolean("achievement", true)) return
        createChannel()
        val notification = NotificationCompat.Builder(
            this,
            "spellstreak.reminders",
        )
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle(title)
            .setContentText(body)
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .build()
        NotificationManagerCompat.from(this).notify(
            System.currentTimeMillis().toInt(),
            notification,
        )
    }
}
