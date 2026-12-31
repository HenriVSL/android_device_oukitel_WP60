package org.lieppos.wp60.torch;

import android.app.AlertDialog;
import android.os.Bundle;
import android.os.SystemProperties;

import androidx.preference.TwoStatePreference;

import com.android.settingslib.widget.SettingsBasePreferenceFragment;

/** Switches the raised torch current, which wp60-torch.rc applies. */
public class TorchSettingsFragment extends SettingsBasePreferenceFragment {
    private static final String PROPERTY = "persist.sys.wp60.bright_torch";

    private TwoStatePreference mSwitch;

    @Override
    public void onCreatePreferences(Bundle savedInstanceState, String rootKey) {
        setPreferencesFromResource(R.xml.torch_settings, rootKey);
        mSwitch = findPreference("bright");
        mSwitch.setChecked(SystemProperties.getBoolean(PROPERTY, false));
        mSwitch.setOnPreferenceChangeListener((preference, value) -> {
            if ((Boolean) value) {
                // The switch moves only after the warning is accepted.
                showWarning();
                return false;
            }
            SystemProperties.set(PROPERTY, "0");
            return true;
        });
    }

    private void showWarning() {
        new AlertDialog.Builder(requireContext())
                .setTitle(R.string.warning_title)
                .setMessage(R.string.warning)
                .setNegativeButton(android.R.string.cancel, null)
                .setPositiveButton(R.string.warning_accept, (dialog, which) -> {
                    SystemProperties.set(PROPERTY, "1");
                    mSwitch.setChecked(true);
                })
                .show();
    }
}
