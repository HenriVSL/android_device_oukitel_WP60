package org.lieppos.wp60.nightlamp;

import android.app.Service;
import android.content.Intent;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.Message;
import android.os.Messenger;
import android.os.RemoteException;
import android.system.ErrnoException;
import android.system.Os;
import android.system.OsConstants;
import android.util.Log;

import java.io.FileDescriptor;
import java.io.IOException;

/**
 * Switches the night vision lamp through the stock LED driver. The lamp goes off
 * when the last client unbinds or dies, and after a time limit.
 */
public class NightLampService extends Service {
    private static final String TAG = "NightLamp";

    private static final String NODE = "/proc/xunhu_led";

    /** The heat of longer use is not known; also saves the battery of a forgotten phone. */
    private static final long TIME_LIMIT_MS = 5 * 60 * 1000;

    // Messages, see Aperture's CameraLampClient
    private static final int MSG_REGISTER = 1;
    private static final int MSG_SET = 2;
    private static final int MSG_STATE = 3;

    private final Handler mHandler = new Handler(Looper.getMainLooper()) {
        @Override
        public void handleMessage(Message msg) {
            switch (msg.what) {
                case MSG_REGISTER:
                    mClient = msg.replyTo;
                    sendState();
                    break;
                case MSG_SET:
                    setLamp(msg.arg1 == 1);
                    sendState();
                    break;
            }
        }
    };
    private final Messenger mMessenger = new Messenger(mHandler);

    private final Runnable mTimeLimit = () -> {
        Log.i(TAG, "Time limit reached");
        setLamp(false);
        sendState();
    };

    private Messenger mClient;
    private boolean mOn;

    @Override
    public void onCreate() {
        super.onCreate();
        // In case an earlier process died with the lamp on
        setLamp(false);
    }

    @Override
    public IBinder onBind(Intent intent) {
        return mMessenger.getBinder();
    }

    @Override
    public boolean onUnbind(Intent intent) {
        mClient = null;
        setLamp(false);
        return false;
    }

    @Override
    public void onDestroy() {
        mHandler.removeCallbacksAndMessages(null);
        setLamp(false);
        super.onDestroy();
    }

    private void setLamp(boolean on) {
        mHandler.removeCallbacks(mTimeLimit);
        try {
            final FileDescriptor fd = Os.open(NODE, OsConstants.O_WRONLY, 0);
            try {
                final byte[] value = {(byte) (on ? '1' : '0')};
                Os.write(fd, value, 0, value.length);
            } finally {
                Os.close(fd);
            }
            mOn = on;
        } catch (ErrnoException | IOException e) {
            Log.e(TAG, "Can't switch the lamp " + (on ? "on" : "off"), e);
        }
        if (mOn) {
            mHandler.postDelayed(mTimeLimit, TIME_LIMIT_MS);
        }
    }

    private void sendState() {
        if (mClient == null) {
            return;
        }
        try {
            mClient.send(Message.obtain(null, MSG_STATE, mOn ? 1 : 0, 0));
        } catch (RemoteException e) {
            mClient = null;
        }
    }
}
