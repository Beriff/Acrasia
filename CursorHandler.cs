using Godot;
using System;

public partial class CursorHandler : CanvasLayer
{
	[Export] public Control Cursor;

	public override void _Ready()
	{
		Input.MouseMode = Input.MouseModeEnum.Hidden;
	}
	
	public override void _Process(double delta)
	{
		Cursor.Position = GetViewport().GetMousePosition();
	}
}
