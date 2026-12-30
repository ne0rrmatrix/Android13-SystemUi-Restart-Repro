using Android.App;
using Android.Content.PM;
using Android.OS;
using Android.Util;

namespace SystemUiRestartRepro;

[Activity(Theme = "@style/Maui.SplashTheme", MainLauncher = true, LaunchMode = LaunchMode.SingleTop, ConfigurationChanges = ConfigChanges.ScreenSize | ConfigChanges.Orientation | ConfigChanges.UiMode | ConfigChanges.ScreenLayout | ConfigChanges.SmallestScreenSize | ConfigChanges.Density)]
public class MainActivity : MauiAppCompatActivity
{
	public static int CreatedCount { get; private set; }

	protected override void OnCreate(Bundle? savedInstanceState)
	{
		CreatedCount++;
		Log.Info("SystemUiRestartRepro", $"Activity created: {CreatedCount}");
		base.OnCreate(savedInstanceState);
	}

	protected override void OnDestroy()
	{
		Log.Info("SystemUiRestartRepro", "Activity destroyed");
		base.OnDestroy();
	}
}
