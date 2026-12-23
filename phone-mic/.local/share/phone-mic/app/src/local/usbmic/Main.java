package local.usbmic;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;

/** Starts the mic service and closes again. */
public class Main extends Activity {
    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        startService(new Intent(this, Mic.class));
        finish();
    }
}
