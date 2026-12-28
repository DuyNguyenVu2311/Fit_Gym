/// The two short questions after a Squat set. The answers are the values
/// CK_AI_NoiDau and CK_AI_NoiMoi accept (FormFeedback in the API).
const painAreas = [
  'Không đau',
  'Đầu gối',
  'Lưng dưới',
  'Hông',
  'Cổ chân',
  'Nơi khác',
];
const tiredAreas = ['Đùi trước', 'Mông', 'Lưng dưới', 'Chưa thấy mỏi'];

String? painHint(String? answer) => answer == null || answer == painAreas.first
    ? null
    : 'Hãy dừng nếu cơn đau tăng lên. Đau kéo dài thì nên đi khám.';

String? tiredHint(String? answer) => switch (answer) {
  'Chưa thấy mỏi' => 'Squat không tạ, ít lần thì chưa mỏi là bình thường.',
  'Lưng dưới' => 'Squat chủ yếu dùng đùi trước và mông. Xem góc thân ở từng lần để biết bạn có gập người nhiều không.',
  _ => null,
};
