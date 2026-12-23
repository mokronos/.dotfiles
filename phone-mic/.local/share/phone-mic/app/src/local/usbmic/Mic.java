package local.usbmic;

import android.app.Notification;
import android.app.Service;
import android.content.Intent;
import android.media.AudioFormat;
import android.media.AudioRecord;
import android.media.MediaRecorder;
import android.net.Credentials;
import android.net.LocalServerSocket;
import android.net.LocalSocket;
import android.os.IBinder;
import android.os.PowerManager;
import android.util.Log;
import java.io.IOException;
import java.io.OutputStream;

/**
 * Streams raw mono s16le 44100 Hz mic audio to one client at a time over the
 * abstract socket "usbmic". Records only while a client is connected, and only
 * accepts adb (shell/root), so other apps on the phone cannot listen in.
 */
public class Mic extends Service implements Runnable {
    private static final int RATE = 44100;
    private Thread worker;

    @Override public IBinder onBind(Intent i) { return null; }

    @Override public int onStartCommand(Intent i, int flags, int id) {
        if (worker == null) {
            startForeground(1, new Notification.Builder(this)
                .setSmallIcon(android.R.drawable.ic_btn_speak_now)
                .setContentTitle("USB Mic")
                .setContentText("Records while the PC is connected").build());
            worker = new Thread(this, "usbmic");
            worker.start();
        }
        return START_STICKY;
    }

    @Override public void run() {
        android.os.Process.setThreadPriority(android.os.Process.THREAD_PRIORITY_URGENT_AUDIO);
        PowerManager.WakeLock lock = ((PowerManager) getSystemService(POWER_SERVICE))
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "usbmic");
        try {
            LocalServerSocket server = new LocalServerSocket("usbmic");
            while (true) {
                LocalSocket client = server.accept();
                lock.acquire();
                try {
                    Credentials c = client.getPeerCredentials();
                    if (c.getUid() == 0 || c.getUid() == 2000) stream(client);
                    else Log.w("usbmic", "refused uid " + c.getUid());
                } catch (IOException e) {
                    Log.i("usbmic", "client gone: " + e);
                } finally {
                    lock.release();
                    try { client.close(); } catch (IOException ignored) { }
                }
            }
        } catch (IOException e) {
            Log.e("usbmic", "server failed", e);
            stopSelf();
        }
    }

    private void stream(LocalSocket client) throws IOException {
        int min = AudioRecord.getMinBufferSize(RATE, AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT);
        AudioRecord rec = new AudioRecord(MediaRecorder.AudioSource.MIC, RATE,
            AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT, Math.max(min, 8192) * 2);
        try {
            if (rec.getState() != AudioRecord.STATE_INITIALIZED) throw new IOException("mic unavailable");
            OutputStream out = client.getOutputStream();
            byte[] buf = new byte[1764]; // 20 ms
            rec.startRecording();
            while (true) {
                int n = rec.read(buf, 0, buf.length);
                if (n <= 0) throw new IOException("read " + n);
                out.write(buf, 0, n);
            }
        } finally {
            rec.release();
        }
    }
}
