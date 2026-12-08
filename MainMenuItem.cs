using Godot;
using System;

public partial class MainMenuItem : Control
{
	[Export] public Control Selector;
	[Export] public Label Label;
	public event Action ItemClicked = delegate {};

	private bool _hovered = false;
	private Vector2 _labelPos;
	
	[Export] public string ItemName
	{
		get => Label.Text;
		set => Label.Text = value;
	}

	private void SetLabelPos() => _labelPos = Label.Position;

	public override void _Ready()
	{
		Selector.Size = Vector2.Zero;
		CallDeferred("SetLabelPos");

		MouseEntered += () =>
		{
			_hovered = true;
			var tween = CreateTween()
			.SetEase(Tween.EaseType.InOut)
			.SetTrans(Tween.TransitionType.Expo)
			.SetParallel();

			tween.TweenMethod(Callable.From((float t) =>
			{
				Selector.Size = Size * new Vector2(1,t) + new Vector2(4000,0);
				Selector.Position = new Vector2(-2000, Size.Y / 2f - Selector.Size.Y / 2f);
			}), 0f, 1f, .15f);
			tween.TweenProperty(Label, "position:x", _labelPos.X + 10, .15f).From(_labelPos.X);
		};
		MouseExited += () =>
		{
			_hovered = false;
			var tween = CreateTween()
			.SetEase(Tween.EaseType.InOut)
			.SetTrans(Tween.TransitionType.Expo)
			.SetParallel();

			tween.TweenMethod(Callable.From((float t) =>
			{
				Selector.Size = Size * new Vector2(1,t) + new Vector2(4000,0);;
				Selector.Position = new Vector2(-2000, Size.Y / 2f - Selector.Size.Y / 2f);
			}), 1f, 0f, .15f);
			tween.TweenProperty(Label, "position:x", _labelPos.X, .15f).From(_labelPos.X + 10);
		};
	}

	public override void _UnhandledInput(InputEvent @event)
	{
		if(
			@event is InputEventMouseButton m 
			&& m.Pressed
			&& m.ButtonIndex == MouseButton.Left
			&& _hovered)
		{
			ItemClicked.Invoke();
		}
	}
}
