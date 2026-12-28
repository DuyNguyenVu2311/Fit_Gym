# Nguồn tham chiếu khoa học cho quy ước bài tập và đánh giá AI (chuẩn IEEE)

Tài liệu này tách rõ phạm vi trích dẫn của từng nguồn để đưa vào Chương 3, Chương 4 và Chương 5 của báo cáo đồ án (không gán sai phạm vi của WHO sang quy ước góc khớp).

## 1. Bảng ánh xạ nguồn theo nội dung

| Nội dung trong Fit_Gym | Nguồn căn cứ | Phạm vi áp dụng cụ thể |
|---|---|---|
| Khuyến nghị tần suất và khối lượng tập sức mạnh trong kế hoạch tập | WHO (2020) [1] | Người trưởng thành 18–64 tuổi nên tập tăng cường cơ bắp ít nhất 2 ngày/tuần cho các nhóm cơ chính, kết hợp 150–300 phút vận động vừa hoặc 75–150 phút vận động mạnh mỗi tuần. WHO không quy định ngưỡng góc khớp cho từng động tác. |
| Nguyên tắc tải, số hiệp/lần, nghỉ giữa hiệp và kỹ thuật nền tảng | NSCA (2016) [2], ACSM (2021) [3] | Căn cứ cho bảng gợi ý Sets/Reps theo 3 mục tiêu (sức mạnh, tăng cơ, sức bền) và quy ước giữ cột sống trung tính, kiểm soát tốc độ hạ tạ. |
| Quy ước kỹ thuật và 5 mã lỗi `Squat` (`SQ-DEPTH`, `SQ-TORSO`, `SQ-HEEL`, `SQ-TEMPO`, `SQ-FATIGUE`) | Myer et al. (2014) [4], Schoenfeld (2010) [5], ACE [6] | Độ sâu squat: nguồn mô tả bằng đùi song song sàn, không cho số góc gối. Ngưỡng 100° là quy ước của đồ án và nông hơn mức song song (khi đùi song song sàn, góc gối thường không quá 90°). Các ý còn lại: thân trên không gập đổ quá mức về trước (`SQ-TORSO`), cả bàn chân áp sàn không nhón gót (`SQ-HEEL`), hạ có kiểm soát (`SQ-TEMPO`), nhận diện suy giảm biên độ do mỏi (`SQ-FATIGUE`). |
| Quy ước kỹ thuật và 5 mã lỗi `Push-up` (`PU-DEPTH`, `PU-SAG`, `PU-PIKE`, `PU-TEMPO`, `PU-FATIGUE`) | Cogley et al. (2005) [7], Gouvali & Boudolos (2005) [8], ACE [9] | Thân người giữ thẳng hàng từ vai qua hông đến cổ chân (tránh võng lưng `PU-SAG` hoặc đẩy mông cao `PU-PIKE`), hạ có kiểm soát (`PU-TEMPO`) đến khi khuỷu tay khoảng 90° (`PU-DEPTH`), theo dõi suy giảm độ sâu do mỏi (`PU-FATIGUE`). |
| Chỉ số đánh giá mô hình đếm lần và phát hiện lỗi | Powers (2011) [10] | Đếm lần dùng sai số tuyệt đối trung bình (MAE) và tỉ lệ đếm đúng từng hiệp; phát hiện lỗi dùng Precision, Recall, F1 trên mẫu TP/FP/FN, báo cáo kèm số đếm gốc khi cỡ mẫu nhỏ. |

## 2. Danh mục tài liệu tham khảo (định dạng IEEE)

[1] World Health Organization, *WHO Guidelines on Physical Activity and Sedentary Behaviour*. Geneva: World Health Organization, 2020. [Online]. Available: https://www.who.int/publications/i/item/9789240015128

[2] G. G. Haff and N. T. Triplett, Eds., *Essentials of Strength Training and Conditioning*, 4th ed. Champaign, IL, USA: Human Kinetics / National Strength and Conditioning Association (NSCA), 2016.

[3] American College of Sports Medicine, *ACSM's Guidelines for Exercise Testing and Prescription*, 11th ed. Philadelphia, PA, USA: Wolters Kluwer, 2021.

[4] G. D. Myer et al., "The Back Squat: A Proposed Assessment of Functional Deficits and Technical Factors That Limit Performance," *Strength and Conditioning Journal*, vol. 36, no. 6, pp. 4–27, Dec. 2014.

[5] B. J. Schoenfeld, "Squatting Kinematics and Kinetics and Their Application to Exercise Performance," *Journal of Strength and Conditioning Research*, vol. 24, no. 12, pp. 3497–3506, Dec. 2010.

[6] American Council on Exercise, "Bodyweight Squat," ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/135/bodyweight-squat/

[7] R. M. Cogley et al., "Comparison of Muscle Activation Using Various Hand Positions During the Push-Up Exercise," *Journal of Strength and Conditioning Research*, vol. 19, no. 3, pp. 628–633, Aug. 2005.

[8] M. K. Gouvali and K. Boudolos, "Dynamic and Electromyographical Analysis in Variants of Push-Up Exercise," *Journal of Strength and Conditioning Research*, vol. 19, no. 1, pp. 146–151, Feb. 2005.

[9] American Council on Exercise, "Push-Up," ACE Exercise Library. [Online]. Available: https://www.acefitness.org/resources/everyone/exercise-library/41/push-up/

[10] D. M. W. Powers, "Evaluation: From Precision, Recall and F-Measure to ROC, Informedness, Markedness and Correlation," *Journal of Machine Learning Technologies*, vol. 2, no. 1, pp. 37–63, 2011.

## 3. Giới hạn bắt buộc ghi trong báo cáo

- Các ngưỡng góc trong `squat_rules.json` và `pushup_rules.json` là **ngưỡng khởi đầu** do đồ án đặt dựa trên mô tả kỹ thuật tổng quát, chưa hiệu chỉnh bằng video người tập thật; chưa thay thế đánh giá trực tiếp của huấn luyện viên hoặc hệ thống bắt chuyển động 3D (motion capture).
- Sai số có thể tăng khi người tập đứng lệch góc 90°, mặc trang phục rộng che khớp hoặc thiếu sáng.
