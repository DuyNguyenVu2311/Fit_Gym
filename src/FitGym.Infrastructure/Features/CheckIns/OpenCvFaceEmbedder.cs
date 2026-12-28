using FitGym.Application.Features.CheckIns;
using OpenCvSharp;
using OpenCvSharp.Dnn;

namespace FitGym.Infrastructure.Features.CheckIns;

/// YuNet (MIT) finds the face and five landmarks; SFace (Apache-2.0) turns the aligned
/// 112x112 crop into a 128-d vector. Models come from opencv/opencv_zoo, see scripts/get-face-models.ps1.
public sealed class OpenCvFaceEmbedder(FaceSettings settings) : IFaceEmbedder, IDisposable
{
    public const string DetectorFile = "face_detection_yunet_2023mar.onnx";
    public const string RecognizerFile = "face_recognition_sface_2021dec.onnx";
    private const int MaxSide = 640;

    // ArcFace template that OpenCV's FaceRecognizerSF.alignCrop maps the five landmarks onto.
    private static readonly Point2f[] Template =
    [
        new(38.2946f, 51.6963f), new(73.5318f, 51.5014f), new(56.0252f, 71.7366f),
        new(41.5493f, 92.3655f), new(70.7299f, 92.2041f)
    ];

    private readonly Lock _gate = new();
    private Net? _recognizer;

    public string ModelVersion => "opencv-yunet-2023mar+sface-2021dec";

    private string ModelPath(string file)
    {
        var path = Path.Combine(settings.ModelDirectory, file);
        return File.Exists(path)
            ? path
            : throw new FileNotFoundException($"Chưa cài mô hình nhận dạng khuôn mặt: {path}. Chạy scripts/get-face-models.ps1.", path);
    }

    public FaceScan Embed(byte[] image)
    {
        using var decoded = Cv2.ImDecode(image, ImreadModes.Color);
        if (decoded.Empty() || decoded.Width < 32 || decoded.Height < 32) return new FaceScan(FaceScanStatus.NoFace, []);
        var scale = Math.Min(1.0, (double)MaxSide / Math.Max(decoded.Width, decoded.Height));
        using var img = new Mat();
        Cv2.Resize(decoded, img, new Size(), scale, scale);

        // OpenCV DNN objects are not thread-safe; the gate handles one person at a time anyway.
        lock (_gate)
        {
            using var detector = FaceDetectorYN.Create(ModelPath(DetectorFile), "", img.Size(), settings.DetectThreshold, 0.3f, 5000);
            using var faces = new Mat();
            detector.Detect(img, faces);
            if (faces.Rows == 0) return new FaceScan(FaceScanStatus.NoFace, []);
            if (faces.Rows > 1) return new FaceScan(FaceScanStatus.MultipleFaces, []);

            var landmarks = Enumerable.Range(0, 5)
                .Select(i => new Point2f(faces.At<float>(0, 4 + 2 * i), faces.At<float>(0, 5 + 2 * i))).ToArray();
            using var from = Mat.FromArray(landmarks);
            using var to = Mat.FromArray(Template);
            using var transform = Cv2.EstimateAffinePartial2D(from, to);
            if (transform is null || transform.Empty())
                return new FaceScan(FaceScanStatus.NoFace, []);
            using var aligned = new Mat();
            Cv2.WarpAffine(img, aligned, transform, new Size(112, 112));

            _recognizer ??= CvDnn.ReadNetFromOnnx(ModelPath(RecognizerFile))
                ?? throw new InvalidOperationException("Không nạp được mô hình SFace.");
            using var blob = CvDnn.BlobFromImage(aligned, 1.0, new Size(112, 112), new Scalar(0, 0, 0), swapRB: true, crop: false);
            _recognizer.SetInput(blob);
            using var output = _recognizer.Forward();
            output.GetArray(out float[] vector);
            var norm = MathF.Sqrt(vector.Sum(x => x * x));
            if (norm <= 1e-6f || float.IsNaN(norm))
                return new FaceScan(FaceScanStatus.NoFace, []);
            return new FaceScan(FaceScanStatus.Ok, vector.Select(x => x / norm).ToArray());
        }
    }

    public void Dispose() => _recognizer?.Dispose();
}
