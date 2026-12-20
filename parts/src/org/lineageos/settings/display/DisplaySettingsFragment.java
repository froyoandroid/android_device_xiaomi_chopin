/*
 * SPDX-License-Identifier: Apache-2.0
 */

package org.lineageos.settings.display;

import android.os.Bundle;

import androidx.preference.Preference;
import androidx.preference.Preference.OnPreferenceChangeListener;
import androidx.preference.SwitchPreferenceCompat;

import com.android.settingslib.widget.SettingsBasePreferenceFragment;

import org.lineageos.settings.R;

public class DisplaySettingsFragment extends SettingsBasePreferenceFragment
        implements OnPreferenceChangeListener {

    private static final String KEY_HIGH_BRIGHTNESS = "high_brightness";

    private SwitchPreferenceCompat mHighBrightness;

    @Override
    public void onCreatePreferences(Bundle savedInstanceState, String rootKey) {
        setPreferencesFromResource(R.xml.display_settings, rootKey);

        mHighBrightness = findPreference(KEY_HIGH_BRIGHTNESS);
        if (HighBrightnessUtils.isSupported(getContext())) {
            mHighBrightness.setOnPreferenceChangeListener(this);
        } else {
            getPreferenceScreen().removePreference(mHighBrightness);
            mHighBrightness = null;
        }
    }

    @Override
    public void onResume() {
        super.onResume();
        if (mHighBrightness != null) {
            mHighBrightness.setChecked(HighBrightnessUtils.isEnabled(getContext()));
        }
    }

    @Override
    public boolean onPreferenceChange(Preference preference, Object newValue) {
        if (preference == mHighBrightness) {
            return HighBrightnessUtils.setEnabled(getContext(), (Boolean) newValue);
        }
        return false;
    }
}
