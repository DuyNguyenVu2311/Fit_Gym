using FitGym.Application.Common;

namespace FitGym.Application.Features.CheckIns;

public enum FaceScanStatus { Ok, NoFace, MultipleFaces }

/// Unit-length face vector of one photo; empty unless Status is Ok.
public sealed record FaceScan(FaceScanStatus Status, float[] Vector);

/// Turns a photo (PNG/JPEG bytes) into a face vector. The photo itself is never stored.
public interface IFaceEmbedder
{
    string ModelVersion { get; }
    FaceScan Embed(byte[] image);
}

public sealed class FaceSettings
{
    public const string ConsentVersion = "FITGYM-FACE-CONSENT-001";
    public string ModelDirectory { get; set; } = "models/face";
    /// Cosine similarity needed to accept a match (OpenCV's SFace default).
    public float MatchThreshold { get; set; } = 0.363f;
    public float DetectThreshold { get; set; } = 0.7f;
}

public sealed record FaceStatus(bool Enrolled, bool ConsentActive, DateTime? EnrolledAt);
public sealed record FaceMatch(int MemberId, string MemberName, float Score);

public interface IFaceService
{
    Task<FaceStatus> GetStatusAsync(int memberId, CancellationToken cancellationToken = default);
    /// Exactly three photos of the same person; records consent and replaces any earlier vector.
    Task<OperationResult> EnrollAsync(int memberId, IReadOnlyList<byte[]> images, string consentVersion, CancellationToken cancellationToken = default);
    /// Deletes the vector and closes the consent.
    Task<OperationResult> WithdrawAsync(int memberId, CancellationToken cancellationToken = default);
    /// One-to-many search among active members with active consent.
    Task<OperationResult<FaceMatch>> IdentifyAsync(byte[] image, CancellationToken cancellationToken = default);
}
