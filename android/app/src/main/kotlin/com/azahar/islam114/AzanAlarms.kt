package com.azahar.islam114

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

internal object AzanAlarms {
    private const val STORAGE = "islam114_azan"
    const val TRIGGER = "com.azahar.islam114.AZAN"
    const val STOP = "com.azahar.islam114.STOP_AZAN"
    private const val FALLBACK = "azan_playback"

    private fun manager(context: Context) = context.getSystemService(AlarmManager::class.java)
    private fun prefs(context: Context) = context.getSharedPreferences(STORAGE, Context.MODE_PRIVATE)

    fun canSchedule(context: Context): Boolean =
        Build.VERSION.SDK_INT < 31 || manager(context).canScheduleExactAlarms()

    private fun raw(context: Context) = prefs(context).getString("entries", "[]") ?: "[]"

    fun status(context: Context): Map<String, Any> = mapOf(
        "allowed" to canSchedule(context),
        "notifications" to context.getSystemService(NotificationManager::class.java).areNotificationsEnabled(),
        "entries" to raw(context)
    )

    private fun entries(json: String): List<JSONObject> {
        val array = JSONArray(json)
        require(array.length() <= 12)
        val unique = mutableSetOf<Int>()
        return List(array.length()) { index ->
            array.getJSONObject(index).also {
                require(it.getInt("id") in 1..1_000_000 && unique.add(it.getInt("id")))
                require(it.getInt("minute") in 0..1439)
                require(it.getString("label").length in 1..100)
            }
        }
    }

    fun save(context: Context, json: String) {
        val replacement = entries(json)
        val previous = entries(raw(context))
        check(prefs(context).edit().putString("entries", json).commit())
        try {
            previous.forEach { manager(context).cancel(pending(context, it.getInt("id"))) }
            if (canSchedule(context)) replacement.forEach { schedule(context, it) }
        } catch (failure: Exception) {
            replacement.forEach { manager(context).cancel(pending(context, it.getInt("id"))) }
            prefs(context).edit().putString("entries", JSONArray(previous).toString()).commit()
            restore(context)
            throw failure
        }
    }

    private fun pending(context: Context, id: Int) = PendingIntent.getBroadcast(
        context, id, Intent(context, AzanAlarmReceiver::class.java).setAction(TRIGGER).putExtra("id", id),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
    )

    // Calendar follows the device time zone and handles a clock moving across midnight.
    private fun nextTime(minute: Int, now: Long): Long {
        val day = Calendar.getInstance().apply { timeInMillis = now }
        fun atTime() = (day.clone() as Calendar).apply {
            set(Calendar.HOUR_OF_DAY, minute / 60)
            set(Calendar.MINUTE, minute % 60)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        val today = atTime()
        if (today > now) return today
        day.add(Calendar.DAY_OF_YEAR, 1)
        return atTime()
    }

    private fun schedule(context: Context, alarm: JSONObject) {
        if (!alarm.optBoolean("enabled", true)) return
        val show = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val next = nextTime(alarm.getInt("minute"), System.currentTimeMillis())
        manager(context).setAlarmClock(AlarmManager.AlarmClockInfo(next, show), pending(context, alarm.getInt("id")))
    }

    fun restore(context: Context) {
        if (canSchedule(context)) {
            runCatching { entries(raw(context)).forEach { schedule(context, it) } }
        }
    }

    fun trigger(context: Context, id: Int) {
        val alarm = entries(raw(context)).firstOrNull { it.getInt("id") == id && it.optBoolean("enabled", true) } ?: return
        // Schedule tomorrow before playback so a process restart doesn't end the routine.
        runCatching { schedule(context, alarm) }
        val audio = Intent(context, AzanPlaybackService::class.java)
            .putExtra("title", alarm.optString("notificationTitle", "Azan alarm"))
            .putExtra("label", alarm.getString("label"))
            .putExtra("stopLabel", alarm.optString("stopLabel", "Stop"))
        runCatching {
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(audio) else context.startService(audio)
        }
    }

    fun notification(context: Context, title: String, label: String, stopLabel: String): Notification {
        val manager = context.getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= 26 && manager.getNotificationChannel(FALLBACK) == null) {
            manager.createNotificationChannel(NotificationChannel(FALLBACK, "Azan alarms", NotificationManager.IMPORTANCE_DEFAULT).apply {
                setSound(null, null)
            })
        }
        val stop = PendingIntent.getService(context, 0, Intent(context, AzanPlaybackService::class.java).setAction(STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val open = PendingIntent.getActivity(context, 0, Intent(context, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        @Suppress("DEPRECATION")
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, FALLBACK) else Notification.Builder(context)
        @Suppress("DEPRECATION")
        return builder.setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title).setContentText(label).setContentIntent(open)
            .setOngoing(true).setCategory(Notification.CATEGORY_ALARM)
            .addAction(android.R.drawable.ic_media_pause, stopLabel, stop).build()
    }
}

class AzanAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == AzanAlarms.TRIGGER) {
            runCatching { AzanAlarms.trigger(context, intent.getIntExtra("id", -1)) }
        } else {
            AzanAlarms.restore(context)
        }
    }
}

class AzanPlaybackService : Service() {
    private var player: MediaPlayer? = null
    private var focus: AudioFocusRequest? = null
    private val handler = Handler(Looper.getMainLooper())
    override fun onBind(intent: Intent?) = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent == null || intent.action == AzanAlarms.STOP) {
            stopSelf()
            return START_NOT_STICKY
        }
        startForeground(114, AzanAlarms.notification(this,
            intent.getStringExtra("title") ?: "Azan alarm",
            intent.getStringExtra("label") ?: "",
            intent.getStringExtra("stopLabel") ?: "Stop"))
        player?.release()
        player = null
        handler.removeCallbacksAndMessages(null)
        val attributes = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC).build()
        val audio = getSystemService(AudioManager::class.java)
        if (Build.VERSION.SDK_INT >= 26) {
            focus?.let { audio.abandonAudioFocusRequest(it) }
            focus = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(attributes)
                .setOnAudioFocusChangeListener { if (it == AudioManager.AUDIOFOCUS_LOSS) stopSelf() }.build()
            if (audio.requestAudioFocus(focus!!) == AudioManager.AUDIOFOCUS_REQUEST_FAILED) {
                stopSelf()
                return START_NOT_STICKY
            }
        }
        runCatching {
            player = MediaPlayer().apply {
                setAudioAttributes(attributes)
                setWakeMode(this@AzanPlaybackService, PowerManager.PARTIAL_WAKE_LOCK)
                assets.openFd("flutter_assets/assets/audio/azan.mp3").use {
                    setDataSource(it.fileDescriptor, it.startOffset, it.length)
                }
                setOnPreparedListener { it.start() }
                setOnCompletionListener { stopSelf() }
                setOnErrorListener { _, _, _ -> stopSelf(); true }
                prepareAsync()
            }
            handler.postDelayed({ stopSelf() }, 5 * 60 * 1000L)
        }.onFailure { stopSelf() }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        player?.release()
        player = null
        if (Build.VERSION.SDK_INT >= 26) focus?.let { getSystemService(AudioManager::class.java).abandonAudioFocusRequest(it) }
        stopForeground(STOP_FOREGROUND_REMOVE)
        super.onDestroy()
    }
}
