import android.content.Context;
import android.location.Location;
import android.location.LocationListener;
import android.location.LocationManager;
import android.location.LocationRequest;
import android.os.Looper;
import java.lang.reflect.Method;

/**
 * Lightweight system-UID daemon that keeps both GPS and FUSED providers warm
 * (HIGH_ACCURACY, 5s interval) so GMS FusedLocationProvider always holds a fresh
 * coordinate from android.hardware.gnss@2.1-service for BALANCED/LOW_POWER clients
 * such as Google Search, Google App, and WebView geolocation.
 */
public class GnssKeepAlive {
    public static void main(String[] args) {
        try {
            Looper.prepareMainLooper();
            Class<?> atClass = Class.forName("android.app.ActivityThread");
            Method sysMain = atClass.getMethod("systemMain");
            Object at = sysMain.invoke(null);
            Method getCtx = atClass.getMethod("getSystemContext");
            Context ctx = (Context) getCtx.invoke(at);
            LocationManager lm = (LocationManager) ctx.getSystemService(Context.LOCATION_SERVICE);
            LocationListener listener = new LocationListener() {
                @Override
                public void onLocationChanged(Location location) {}
            };
            LocationRequest hiAcc = new LocationRequest.Builder(5000L)
                .setQuality(LocationRequest.QUALITY_HIGH_ACCURACY)
                .setMinUpdateIntervalMillis(2000L)
                .build();
            lm.requestLocationUpdates(LocationManager.GPS_PROVIDER, hiAcc, ctx.getMainExecutor(), listener);
            lm.requestLocationUpdates(LocationManager.FUSED_PROVIDER, hiAcc, ctx.getMainExecutor(), listener);
            System.out.println("GnssKeepAlive active on GPS + FUSED (HIGH_ACCURACY 5s)");
            Looper.loop();
        } catch (Throwable t) {
            t.printStackTrace();
            System.exit(1);
        }
    }
}
