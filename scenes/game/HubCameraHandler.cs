
using Godot;

public partial class HubCameraHandler : Camera3D
{
    [ExportGroup("Movement")]
    [Export] public float MaxDistance = 5.0f;
    [Export] public float DragSensitivity = 0.02f;

    [ExportGroup("Smoothness")]
    [Export] public float SmoothSpeed = 8.0f;

    [ExportGroup("Drag Falloff")]
    [Export] public float FalloffExponent = 2.0f;

    private Vector3 centerPosition;
    private Vector3 targetOffset = Vector3.Zero;
    private Vector3 currentOffset = Vector3.Zero;

    private Vector2 lastMousePosition;

    public override void _Ready()
    {
        centerPosition = Position;
    }

    public override void _Input(InputEvent @event)
    {
        if (@event is InputEventMouseButton mouseButton &&
            mouseButton.ButtonIndex == MouseButton.Left)
        {
            lastMousePosition = mouseButton.Position;
        }

        if (@event is InputEventMouseMotion motion)
        {

            // Calculate distance from center on XZ plane
            float distance = new Vector2(
                targetOffset.X,
                targetOffset.Z
            ).Length();

            float normalizedDistance = Mathf.Clamp(
                distance / MaxDistance, 0f, 1f
            );

            // Drag strength falls off near the boundary
            float dragPower = Mathf.Pow(
                1.0f - normalizedDistance,
                FalloffExponent
            );

            // Convert mouse movement to camera-relative XZ movement
            Vector3 right = GlobalTransform.Basis.X;
            Vector3 forward = -GlobalTransform.Basis.Z;

            right.Y = 0;
            forward.Y = 0;

            right = right.Normalized();
            forward = forward.Normalized();

            Vector3 movement =
                right * motion.Relative.X +
                forward * -motion.Relative.Y;

            targetOffset += movement * DragSensitivity * dragPower;

            // Keep movement inside a circular boundary
            Vector2 offsetXZ = new Vector2(
                targetOffset.X,
                targetOffset.Z
            );

            if (offsetXZ.Length() > MaxDistance)
                offsetXZ = offsetXZ.Normalized() * MaxDistance;

            targetOffset.X = offsetXZ.X;
            targetOffset.Z = offsetXZ.Y;
        }
    }

    public override void _Process(double delta)
    {
        float weight = 1.0f -
            Mathf.Exp(-SmoothSpeed * (float)delta);

        currentOffset = currentOffset.Lerp(targetOffset, weight);

        // Only move on the XZ plane
        GlobalPosition = new Vector3(
            centerPosition.X + currentOffset.X,
            centerPosition.Y,
            centerPosition.Z + currentOffset.Z
        );
    }
}
