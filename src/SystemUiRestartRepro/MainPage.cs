namespace SystemUiRestartRepro;

public class MainPage : ContentPage
{
	readonly Label createdCount = new() { FontAttributes = FontAttributes.Bold };

	public MainPage()
	{
		Title = "System UI restart repro";
		Content = new VerticalStackLayout
		{
			Padding = 20,
			Spacing = 12,
			Children =
			{
				new Label { FontSize = 16, Text = "Shows how often Android has created the activity of this app. Run repro.ps1, which restarts System UI twice, and watch the number." },
				createdCount
			}
		};
	}

	protected override void OnAppearing()
	{
		base.OnAppearing();
		createdCount.Text = $"Activity created: {MainActivity.CreatedCount}";
	}
}
