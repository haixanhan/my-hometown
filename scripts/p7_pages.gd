extends RefCounted

# Spoken recollections are separate from the short, first-person notebook text.
const CLUES := [
	[],
	["Hẻm Hoa Giấy", "Sao mình biết khúc này từng có một cây to nhỉ?", "Mình nhớ bóng râm ở khúc rẽ trước cả khi nhìn thấy gốc cây."],
	["Hai đầu bánh", "Cô Lan kể «Có đứa cứ xin cô cắt cả hai đầu. Nó ăn một đầu, đầu kia gói giấy mang ra sân. Cô hỏi đem cho ai, nó chỉ cười.»", "Có đứa trẻ luôn để dành một đầu bánh cho bạn."],
	["Tấm thảm đỏ", "Cốc, cốc… Mình đang chờ ai gõ lại vậy?", "Gõ hai tiếng rồi tự nhiên mình dừng lại, chờ tiếng thứ ba."],
	["Mép ghế", "Ở đây có một ngôi sao… Ai vẽ thiếu mất một cánh rồi.", "Dưới mép ghế có ngôi sao chỉ bốn cánh."],
	["Chiếc bát con", "Bác Năm vừa tráng bát vừa cười. «Hai đứa chia nhau cái quẩy. Một đứa bẻ ăn giòn, đứa kia ngâm đến mềm nhũn. Thế con thích ăn sao?»", "Có hai đứa trẻ thường chia nhau quẩy ở quán Bác Năm."],
	["Cái rổ tre", "Cô Mai đưa tay về phía mình. «Tí ơi, lấy cô cái rổ… Ấy chết, cô gọi quen miệng.»", "Cô Mai lỡ gọi mình là Tí."],
	["Nếp gấp", "Ơ, gấp thêm một nếp này để làm gì ấy nhỉ?", "Tay mình cứ tự gập một nếp nhỏ ở mũi thuyền."],
	["Góc tấm ảnh", "Sau lưng mọi người có hai đứa trẻ ngồi sát nhau. Một đứa cầm đèn đỏ. Đứa kia mặc áo thêu ngôi sao bốn cánh.", "Hai đứa trẻ quay lưng. Một chiếc đèn đỏ và một ngôi sao thiếu cánh."],
	["Viên giữ chỗ", "Tuấn khựng tay. «Cậu cũng biết để dành chỗ à? Hồi nhỏ mình với một đứa bạn cứ đặt viên trắng ở ngoài thế này.»", "Tuấn cũng biết trò để dành một viên sỏi trắng ngoài bàn chơi."],
	["Dưới mặt bàn", "Hai cái tên ngoáy bằng phấn dưới nếp gấp. Tuấn ☆   Tí ✧\nPhía dưới là mấy chữ xiêu vẹo “ĐỂ DÀNH CHỖ”.", "Tuấn và Tí đã viết lời hẹn dưới chiếc bàn của sân chung."],
]
const LATE := ["", "Vẫn còn gốc cây hồi mình hay trèo.", "Cô Lan cười. «Tí, hôm nay cô cắt cả hai đầu cho con nhé?»",
	"Vẫn là hai tiếng gõ của tụi mình.", "Hồi ấy mình toàn quên vẽ cánh cuối.",
	"Bác Năm đặt cái bát con cạnh tô. «Tí này, giờ con thích ăn quẩy kiểu nào?»",
	"Cô Mai cười. «Lần này cô gọi đúng rồi nhé, Tí.»", "Nếp gấp để thuyền biết đường về.",
	"Đúng là chiếc áo của mình. Tuấn ngồi bên trái, tay vẫn giữ chiếc đèn đỏ.",
	"Tuấn cười. «Tớ cứ tưởng chỉ mình tớ còn nhớ viên sỏi này.»", "Nét chữ của mình vẫn chẳng đều hơn hồi ấy là mấy."]
const QUESTIONS := [
	["Tí là ai hả bà?", "«Tên ở nhà của một đứa bé bằng chừng này.» Bà Sáu đặt tay ngang vạch thấp trên khung cửa. «Tuấn cao hơn nó một đốt tay.»"],
	["Mẹ bạn ấy tên gì?", "Bà đọc cả họ và tên. Mình nghe đến tiếng cuối thì sững lại. Trùng cả tên đệm của mẹ. «Bà cứ tưởng mẹ con kể rồi.»"],
	["Nhà ấy dọn đi bao giờ?", "«Sát Rằm, chừng mười lăm năm rồi. Dọn sớm lắm, cô Lan còn chưa mở lò. Nó ôm khư khư cái đèn xanh.»"],
	["Ai đứng đợi ngoài ngõ?", "«Thằng Tuấn. Nó ngồi bó gối trên bậc cửa. Bà rủ ăn chè, nó xin hai cái thìa rồi lại ngồi chờ.»"]
]
const BOX := [
	["Chiếc áo nhỏ", "Áo đã chật, đường chỉ mẹ thêu vẫn còn nguyên. Ngôi sao có bốn cánh. Nút thắt mặt trong cộm lên đúng chỗ từng làm mình ngứa."],
	["Viên sỏi trắng", "Viên sỏi nằm gọn trong lòng bàn tay, một bên mòn nhẵn. Mình nhớ cảm giác lăn nó qua lại trong lúc chờ đến lượt."],
	["Ảnh gia đình", "Mẹ còn để tóc dài. Đứa bé trước cửa nhà đứng nhón chân cho cao bằng vạch trên. Mặt sau có nét mực tím."],
	["Tranh bút sáp", "Hai đứa trẻ vẽ bằng những nét tròn xoe. Một đèn đỏ, một đèn xanh. Giữa hai đứa là một ô gạch để trống."],
	["Đèn xanh", "Giấy bóng đã rách, lộ ra hai vết khía trên cán. Một dài, một ngắn. Trên thanh tre còn nửa ngôi sao."],
]
const SEEDS := [
	[],
	["Chiếc ghế con", "Một chân ghế quấn dây. Bác Tư dặn «Cái nhỏ cứ để đấy, chú sửa được.»"],
	["Mẩu giấy của mẹ", "«Nhà cô giới thiệu có gần chợ không con? Nếu thiếu gì thì nhắn mẹ.»"],
	["Cuộc gọi bên bếp", "Bà Sáu mỉm cười. «Ừ, ăn uống được. Hôm qua còn chạy sang đây…»"],
	["Chậu mai sứt miệng", "Cây mai chưa nở. Trên khung cửa sát chậu có hai vạch đo chiều cao, cách nhau đúng một đốt tay."],
	["Bát con", "Bác Năm tráng thêm một chiếc bát con."],
	["Hộp trà", "Bà Sáu cuộn dây buộc bánh, nhét vào hộp trà cũ. Trên mảnh giấy gói còn dính ở góc hộp có một bông mai vẽ tay."],
	["Cuốn sổ bìa nâu", "Một vệt dầu loang che mất mấy chữ sau chữ “Nhà…”. Cạnh sổ có một tấm ảnh úp mặt xuống kệ."],
	["Quai vali", "Quai da sờn ở đúng chỗ mẹ hay xách. Một mép giấy đỏ ló ra dưới lớp lót."],
	["Vết tròn trên bàn", "Bác Tư rê ngón tay theo vết tròn. «Hồi ấy phải lót nồi bằng mấy tờ lịch. Thế mà vẫn in dấu.»"],
]
const CHOICES := ["Xin lỗi vì đã để cậu chờ.", "May mà cậu vẫn còn nhớ.", "Giờ mình chơi tiếp nhé?"]
const REPLIES := ["Hồi đó tụi mình có biết gì đâu.", "Suýt nữa thì tớ chẳng nhận ra cậu.", "Cậu đi trước đi."]
