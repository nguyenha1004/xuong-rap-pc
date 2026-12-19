class_name StepBuilder
## Sinh danh sách bước lắp ráp theo cấu hình người chơi đã chọn.
## Mỗi bước: {id, title, install, target, why, q, opts: [{t, ok, fb}], tip}
##   install: tên bộ phận sẽ hiện trên mô hình 3D sau khi làm đúng ("" nếu không có)
##   target:  vùng trên mô hình người chơi phải nhấp vào ("" nếu không cần nhấp)
##
## Gợi ý học: thử thêm một bước mới (ví dụ "Đi dây gọn gàng") vào giữa danh sách.


static func _o(t: String, fb: String, ok := false) -> Dictionary:
	return {"t": t, "fb": fb, "ok": ok}


static func build(b: Dictionary) -> Array:
	var cpu: Dictionary = b.cpu
	var mobo: Dictionary = b.mobo
	var ram: Dictionary = b.ram
	var gpu: Dictionary = b.gpu
	var storage: Dictionary = b.storage
	var psu: Dictionary = b.psu
	var cooler: Dictionary = b.cooler
	var cs: Dictionary = b["case"]
	var lga: bool = cpu.socket != "AM4"
	var nvme: bool = storage.kind == "nvme"
	var has_gpu: bool = gpu.id != "none"
	var air: bool = cooler.type == "air"
	var form_name: String = "Mini-ITX" if mobo.form == "ITX" else mobo.form
	var s: Array = []

	s.append({"id": "prep", "title": "Chuẩn bị bàn làm việc", "install": "", "target": "",
		"why": "Tĩnh điện từ cơ thể có thể làm hỏng linh kiện mà bạn không hề cảm thấy. Chuẩn bị tốt giúp lắp an toàn và không thất lạc ốc vít.",
		"q": "Trước khi mở hộp linh kiện, bạn làm gì?",
		"opts": [
			_o("Làm trên bàn gỗ hoặc nhựa khô ráo, chạm tay vào khung kim loại của case để xả tĩnh điện, chuẩn bị tua vít bake số 2 và khay đựng ốc.", "Đúng. Đeo vòng chống tĩnh điện thì càng an toàn.", true),
			_o("Trải thảm len hoặc chăn lên sàn cho êm rồi ngồi lắp.", "Len và vải tổng hợp rất dễ tích tĩnh điện. Hãy làm trên bề mặt cứng, không phải vải."),
			_o("Cắm điện nguồn và bật thử trước cho chắc nó chạy.", "Không bao giờ thao tác linh kiện khi nguồn đang có điện. Nguồn chỉ cắm điện ở bước khởi động cuối cùng.")],
		"tip": "Đặt mainboard lên chính hộp giấy của nó khi lắp CPU, RAM, SSD. Không đặt lên túi chống tĩnh điện màu bạc, vì mặt ngoài túi có thể dẫn điện."})

	var cpu_tip: String
	if lga:
		cpu_tip = "Socket %s là kiểu LGA: chân tiếp xúc nằm trên mainboard, rất mỏng manh. Nắp nhựa bảo vệ sẽ tự bật ra khi hạ cần khóa. Hãy giữ lại nắp này, cửa hàng thường yêu cầu khi bảo hành main." % cpu.socket
	else:
		cpu_tip = "AM4 là kiểu PGA: hàng trăm chân nằm dưới CPU. Cầm CPU ở cạnh, tuyệt đối không chạm vào chân."
	s.append({"id": "cpu", "title": "Lắp CPU vào socket", "install": "cpu", "target": "socket",
		"why": "CPU được lắp khi mainboard còn nằm ngoài case, vì lúc này dễ thao tác và nhìn rõ nhất.",
		"q": "Bạn đặt %s vào socket %s như thế nào?" % [cpu.name, cpu.socket],
		"opts": [
			_o("Gạt cần khóa lên, căn dấu tam giác ở góc CPU trùng với dấu tam giác trên socket, đặt thẳng xuống nhẹ nhàng, rồi hạ cần khóa.", "Chuẩn. CPU chỉ vừa theo đúng một hướng, không cần dùng lực.", true),
			_o("Ấn mạnh CPU xuống cho chắc chắn trước khi hạ cần khóa.", "Ấn mạnh có thể làm cong các chân tiếp xúc trên socket. Cong chân socket LGA thường bị từ chối bảo hành." if lga else "AM4 là kiểu PGA: chân nằm trên CPU. Ấn mạnh có thể làm cong hoặc gãy chân CPU."),
			_o("Xoay thử CPU từng góc cho đến khi nó lọt vào.", "Xoay hay trượt CPU trên socket sẽ làm cong chân. Luôn căn dấu tam giác trước khi đặt.")],
		"tip": cpu_tip})

	var ram_step: Dictionary
	if mobo.slots == 4 and ram.sticks == 2:
		ram_step = {"q": "Main có 4 khe RAM (A1, A2, B1, B2 tính từ CPU ra). Bạn cắm 2 thanh vào đâu?", "opts": [
			_o("Khe A2 và B2 (khe thứ 2 và thứ 4 tính từ CPU). Mở lẫy, căn khấc, ấn mạnh hai đầu đến khi nghe tiếng “tách”.", "Đúng. A2 + B2 là cặp khe hãng khuyên dùng để chạy kênh đôi ổn định nhất.", true),
			_o("Hai khe sát nhau gần CPU nhất (A1, A2) cho gọn.", "Hai khe sát nhau cùng một kênh, máy sẽ chạy kênh đơn và băng thông giảm một nửa. Xem sách hướng dẫn: thường là A2 + B2."),
			_o("Khe nào cũng được, RAM giống nhau mà.", "Vị trí khe ảnh hưởng đến kênh đôi và khả năng chạy bus cao. Luôn xem sơ đồ khe trong sách hướng dẫn mainboard.")]}
	elif ram.sticks == 4:
		ram_step = {"q": "Bạn có kit 4 thanh RAM cho 4 khe. Cần lưu ý gì?", "opts": [
			_o("Cắm đủ 4 khe, ấn đến khi nghe “tách”. Lần khởi động đầu chờ lâu hơn, và có thể phải hạ bus trong BIOS nếu máy không ổn định.", "Đúng. 4 thanh tải nặng bộ điều khiển bộ nhớ trong CPU.", true),
			_o("Bật XMP/EXPO mức cao nhất, 4 thanh chắc chắn chạy ổn như 2 thanh.", "Với DDR5, 4 thanh thường không chạy được bus quảng cáo. Có thể gây treo máy, màn hình xanh, lỗi dữ liệu."),
			_o("Trộn thêm thanh RAM cũ khác hãng cho đủ dung lượng.", "Trộn RAM khác hãng hay khác lô rất dễ gây lỗi khởi động. Luôn dùng một kit mua cùng lúc.")]}
	elif ram.sticks == 1:
		ram_step = {"q": "Bạn chỉ có 1 thanh RAM. Cắm vào khe nào?", "opts": [
			_o("Khe được sách hướng dẫn chỉ định cho 1 thanh (thường là A2). Căn khấc rồi ấn đến khi nghe tiếng “tách”.", "Đúng. Nhưng nhớ rằng 1 thanh nghĩa là kênh đơn. Lần sau nên mua kit 2 thanh.", true),
			_o("Khe xa CPU nhất cho mát.", "Nhiệt độ không phải vấn đề với RAM. Quan trọng là đúng khe được chỉ định, nếu không máy có thể không khởi động."),
			_o("Khe nào cũng được.", "Một số main chỉ khởi động khi khe A2 (hoặc A1) có RAM. Luôn đọc sách hướng dẫn.")]}
	else:
		ram_step = {"q": "Main có 2 khe RAM. Dấu hiệu nào cho biết bạn đã cắm RAM đúng?", "opts": [
			_o("Khấc trên thanh RAM khớp gờ trong khe, ấn đều hai đầu đến khi lẫy tự khóa và nghe tiếng “tách”.", "Đúng. RAM cắm chưa hết là nguyên nhân số 1 khiến máy không lên hình.", true),
			_o("Ấn nhẹ thấy RAM đứng vững là được.", "RAM cắm chưa hết khe là lỗi rất phổ biến. Phải nghe “tách” và thấy lẫy khóa đóng lại."),
			_o("Nếu khó vào thì xoay ngược thanh RAM lại.", "RAM chỉ có một chiều đúng nhờ khấc lệch tâm. Cắm ngược và ấn mạnh có thể làm hỏng RAM và main.")]}
	var ram_tip := "RAM %s có khấc ở vị trí riêng nên không thể cắm nhầm DDR4 vào khe DDR5 và ngược lại." % ram.type
	if ram.type == "DDR5":
		ram_tip += " DDR5 có chip quản lý nguồn ngay trên thanh RAM, nên cầm ở cạnh, tránh chạm chân vàng."
	s.append({"id": "ram", "title": "Lắp RAM", "install": "ram", "target": "ram",
		"why": "Lắp RAM trước tản nhiệt CPU, vì tản khí lớn có thể che mất khe RAM gần socket.",
		"q": ram_step.q, "opts": ram_step.opts, "tip": ram_tip})

	if nvme:
		s.append({"id": "m2", "title": "Lắp SSD M.2 NVMe", "install": "storage", "target": "m2",
			"why": "Khe M.2 thường nằm dưới tấm tản nhiệt, gần khe VGA. Lắp SSD trước VGA, nếu không sẽ phải tháo VGA ra.",
			"q": "Main có tấm tản nhiệt kim loại che khe M.2. Bạn lắp SSD thế nào?",
			"opts": [
				_o("Tháo tấm tản, cắm SSD nghiêng khoảng 30° vào khe M.2 gần CPU nhất, hạ xuống, khóa bằng ốc hoặc chốt, bóc lớp nilon trên miếng đệm tản nhiệt rồi lắp tấm tản lại.", "Chuẩn. Khe gần CPU nhất thường nối thẳng vào CPU nên nhanh nhất.", true),
				_o("Giữ nguyên lớp nilon trên miếng đệm tản nhiệt cho sạch.", "Lớp nilon cách nhiệt, khiến SSD nóng và tự giảm tốc. Luôn bóc nilon ở mọi miếng đệm nhiệt."),
				_o("Cắm thẳng đứng rồi bẻ mạnh cho nằm xuống vừa lỗ ốc.", "SSD phải cắm nghiêng rồi hạ xuống nhẹ nhàng. Bẻ mạnh có thể nứt mạch SSD hoặc gãy khe.")],
			"tip": "SSD Gen5 rất nóng, bắt buộc phải có tản nhiệt. Hãy cắm vào khe M.2 ghi “PCIe 5.0” trên main." if storage.get("gen5", false) else "Một số khe M.2 phụ dùng chung băng thông với cổng SATA hoặc khe PCIe dưới. Đọc sách hướng dẫn trước khi dùng nhiều ổ."})

	if air:
		var ctip := "Cắm dây quạt tản vào chân CPU_FAN trên main. Tản cao %dmm, case cho phép tối đa %dmm." % [cooler.height, cs.coolerMax]
		if cooler.id == "dual":
			ctip += " Tản tháp đôi có thể cấn RAM có tản cao; nếu cấn, dịch quạt trước lên cao một chút."
		s.append({"id": "cooler", "title": "Lắp tản nhiệt CPU", "install": "cooler", "target": "socket",
			"why": "Tản khí được lắp khi main còn ngoài case cho dễ thao tác. Keo tản nhiệt lấp đầy các khe hở siêu nhỏ giữa CPU và đế tản.",
			"q": "Đế tản nhiệt có dán sẵn một lớp nilon. Bạn xử lý thế nào?",
			"opts": [
				_o("Bóc lớp nilon dưới đế tản, nặn một chấm keo cỡ hạt đậu ở giữa CPU (hoặc dùng keo bôi sẵn), đặt tản xuống và vặn ốc chéo nhau từng chút một.", "Đúng. Lực ép sẽ tự dàn đều keo.", true),
				_o("Bôi thật nhiều keo kín cả mặt CPU cho mát.", "Keo thừa tràn ra cạnh socket, nhất là loại keo dẫn điện, có thể gây chập. Một chấm cỡ hạt đậu là đủ."),
				_o("Giữ lớp nilon để bảo vệ đế đồng, bôi keo lên trên nilon.", "Lỗi kinh điển: nilon cách nhiệt khiến CPU lên 100°C và tắt máy chỉ sau vài phút.")],
			"tip": ctip})

	s.append({"id": "standoff", "title": "Chuẩn bị case: cọc đồng & I/O shield", "install": "standoff", "target": "mount",
		"why": "Cọc đồng (standoff) nâng mainboard lên khỏi vách case kim loại để mặt sau main không chạm vỏ.",
		"q": "Case bắt sẵn cọc đồng theo chuẩn ATX. Main của bạn là %s. Bạn làm gì?" % form_name,
		"opts": [
			_o("So lỗ ốc trên main với cọc đồng trên case, chỉ giữ cọc trùng lỗ ốc và tháo cọc thừa. Lắp I/O shield vào lưng case nếu main chưa gắn sẵn.", "Đúng. Mỗi cọc đồng phải có một con ốc tương ứng trên main.", true),
			_o("Giữ nguyên hết cọc đồng, càng nhiều càng đỡ chắc.", "Cọc thừa không trùng lỗ ốc sẽ chạm vào mạch dưới main, gây chập: máy không lên hoặc hỏng main."),
			_o("Bỏ hết cọc đồng, bắt main thẳng lên vách case cho chắc.", "Mặt sau mainboard đầy mối hàn dẫn điện. Chạm thẳng vào vách kim loại sẽ chập ngay khi bật máy.")],
		"tip": ("Main %s dùng ít lỗ ốc hơn ATX nên rất dễ thừa cọc. " % form_name if mobo.form != "ATX" else "") + "Mép I/O shield khá sắc, cẩn thận đứt tay, và lắp đúng chiều theo vị trí các cổng."})

	var on_board := "CPU, RAM" + (", SSD" if nvme else "") + (" và tản nhiệt" if air else "")
	s.append({"id": "mobo", "title": "Đặt mainboard vào case", "install": "mobo", "target": "mount",
		"why": "Lúc này %s đã nằm trên main. Ta đưa cả cụm vào case." % on_board,
		"q": "Khi bắt ốc giữ mainboard, bạn làm thế nào?",
		"opts": [
			_o("Đặt main nghiêng để cổng I/O lọt vào I/O shield, bắt ốc theo thứ tự đối chéo, vặn vừa chặt tay là dừng.", "Chuẩn. Vừa chặt là đủ giữ main chắc chắn.", true),
			_o("Siết từng con ốc thật mạnh hết cỡ.", "Siết quá lực có thể làm nứt mạch in nhiều lớp của main hoặc trờn ren cọc đồng."),
			_o("Bắt 1–2 con ốc là đủ, sau này tháo cho nhanh.", "Main thiếu ốc sẽ bị võng khi cắm VGA và cáp nguồn, dễ cong khe PCIe. Bắt đủ tất cả các lỗ.")],
		"tip": "Trước khi đặt main, kiểm tra dây front panel và dây quạt trong case không bị kẹt bên dưới."})

	if not air:
		s.append({"id": "aio", "title": "Lắp tản nước AIO %dmm" % cooler.rad, "install": "cooler", "target": "radiator",
			"why": "Với tản AIO, radiator được bắt vào case trước, sau đó mới gắn đầu bơm (pump) lên CPU.",
			"q": "Bạn đặt radiator ở đâu?",
			"opts": [
				_o("Ở nóc case (quạt thổi ra), hoặc mặt trước với ống nằm phía dưới, sao cho đầu bơm không bao giờ là điểm cao nhất của hệ thống.", "Đúng. Bọt khí sẽ đọng ở radiator thay vì ở bơm.", true),
				_o("Ở đáy case, thấp hơn cả đầu bơm.", "Bọt khí luôn nổi lên điểm cao nhất. Nếu đó là đầu bơm, bơm sẽ chạy khô, kêu ồn và nhanh hỏng."),
				_o("Vị trí nào cũng được; không cần keo tản vì đã làm mát bằng nước.", "Đầu bơm vẫn cần keo tản nhiệt để tiếp xúc tốt với CPU. Vị trí radiator cũng rất quan trọng.")],
			"tip": "Cắm dây bơm vào chân AIO_PUMP (hoặc CPU_FAN), dây quạt radiator vào CPU_FAN hoặc CPU_OPT. Bơm nên chạy tốc độ cao cố định."})

	var psu_tip: String = "Nguồn full modular: chỉ cắm những sợi cáp thật sự cần. Chỉ dùng cáp đi kèm đúng nguồn đó: cáp modular của các hãng có sơ đồ chân khác nhau." if psu.modular else "Nguồn dây liền (non-modular) có sẵn mọi dây; giấu dây thừa vào khoang dưới tấm che nguồn."
	if psu.get("form", "ATX") == "SFX":
		psu_tip += " Nguồn SFX nhỏ hơn ATX; trong case ATX phải dùng ke chuyển đi kèm."
	if psu.tier == "D":
		psu_tip += " Cảnh báo: nguồn không thương hiệu là linh kiện rủi ro nhất trong cấu hình này."
	s.append({"id": "psu", "title": "Lắp nguồn (PSU)", "install": "psu", "target": "psu",
		"why": "Nguồn nằm ở đáy case, dưới tấm che (PSU shroud). Lắp trước khi đi dây để dễ luồn cáp ra phía sau.",
		"q": "Case có lỗ thông gió ở đáy kèm lưới lọc bụi. Bạn đặt nguồn thế nào?",
		"opts": [
			_o("Quạt nguồn úp xuống lỗ thông gió đáy để hút khí mát từ dưới, gạt công tắc nguồn về O (tắt), bắt 4 ốc ở lưng case.", "Đúng. Nguồn hút khí mát riêng, không lấy khí nóng của VGA.", true),
			_o("Quạt nguồn hướng lên trên, vào trong case.", "Khi case có lỗ đáy và chân đế, quạt nguồn nên úp xuống. Hướng lên, nguồn sẽ hút khí nóng từ VGA."),
			_o("Bật sẵn công tắc nguồn ở I cho khỏi quên.", "Luôn để công tắc ở O khi còn lắp ráp. Chỉ gạt sang I sau khi đã kiểm tra xong mọi thứ.")],
		"tip": psu_tip})

	if not nvme:
		s.append({"id": "sata", "title": "Lắp ổ " + ("HDD" if storage.kind == "hdd" else "SSD SATA"), "install": "storage", "target": "bay",
			"why": "Ổ SATA cần 2 dây: cáp dữ liệu SATA nối với main và dây nguồn SATA từ PSU.",
			"q": "Bạn kết nối ổ SATA như thế nào?",
			"opts": [
				_o("Bắt ổ vào khay, cắm cáp dữ liệu SATA (dây dẹt nhỏ) vào cổng SATA trên main và dây nguồn SATA (đầu dài hình chữ L) từ nguồn.", "Đúng, cần đủ cả hai dây.", true),
				_o("Chỉ cần cáp dữ liệu, ổ sẽ lấy điện từ main.", "Cáp dữ liệu SATA không mang điện. Thiếu dây nguồn SATA, ổ không chạy và Windows không thấy ổ."),
				_o("Dùng đầu chuyển Molex sang SATA loại nhựa đúc giá rẻ.", "Đầu chuyển Molex sang SATA loại đúc rẻ tiền nổi tiếng gây chập cháy. Dùng dây SATA nguyên bản của nguồn.")],
			"tip": "HDD có đĩa quay: bắt chặt ốc chống rung, không di chuyển máy khi đang chạy. Nên cài Windows trên SSD, dùng HDD làm ổ phụ." if storage.kind == "hdd" else "SSD SATA 2.5 inch có thể gắn ở khay sau vách main hoặc trên tấm che nguồn."})

	s.append({"id": "cables", "title": "Cắm dây nguồn cho mainboard", "install": "cables", "target": "power",
		"why": "Mainboard cần điện cho chính nó và cho CPU qua hai đầu cắm riêng.",
		"q": "Mainboard cần những dây nguồn nào từ PSU?",
		"opts": [
			_o("Dây 24-pin ATX ở cạnh phải main, và dây 8-pin (4+4) EPS ghi chữ “CPU” ở góc trên bên trái, cạnh socket.", "Chuẩn. Thiếu một trong hai là máy không lên.", true),
			_o("Chỉ cần dây 24-pin, dây CPU 8-pin không bắt buộc.", "Thiếu dây EPS 8-pin, CPU không có điện: quạt có thể quay nhưng máy không lên hình. Lỗi rất phổ biến vì đầu cắm này nằm khuất ở góc trên."),
			_o("Cắm dây “PCIe” 8-pin của VGA vào ổ CPU 8-pin vì nhìn giống nhau.", "Đầu PCIe 8-pin và EPS 8-pin có sơ đồ chân khác nhau. Dây trên nguồn có in chữ “CPU” hoặc “PCIe”. Cắm nhầm có thể gây chập.")],
		"tip": ("Main có thêm một ổ EPS phụ. Với CPU ngốn điện như %s, nên cắm cả hai." % cpu.name) if cpu.heat > 200 and mobo.vrm >= 300 else "Luồn dây EPS qua lỗ góc trên bên trái trước khi lắp tản to hoặc radiator, nếu không sẽ rất khó với tới."})

	if has_gpu:
		var gtip: String
		if not gpu.hpwr and gpu.pin8 == 0:
			gtip = "Card chỉ %dW nên không cần cắm dây nguồn phụ: toàn bộ điện lấy từ khe PCIe." % gpu.tdp
		elif gpu.len >= 320 or gpu.tdp >= 300:
			gtip = "Card dài %dmm và nặng, nên dùng giá đỡ chống võng để bảo vệ khe PCIe." % gpu.len
		else:
			gtip = "Card dài %dmm, case cho phép tối đa %dmm." % [gpu.len, cs.gpuMax]
		if mobo.form == "ITX":
			s.append({"id": "gpu", "title": "Lắp card đồ họa (VGA)", "install": "gpu", "target": "pcie",
				"why": "VGA lắp gần cuối vì nó to, che khe M.2 và cản tay khi đi dây.",
				"q": "Main Mini-ITX chỉ có một khe PCIe x16. Khi lắp VGA cần chú ý gì?",
				"opts": [
					_o("Tháo nắp chắn PCI ở lưng case, cắm thẳng đến khi lẫy khóa bật, rồi bắt ốc giữ card vào khung case.", "Đúng. Ốc ở khung case gánh phần lớn trọng lượng card.", true),
					_o("Không cần bắt ốc, khe PCIe đủ giữ card.", "Không bắt ốc, toàn bộ trọng lượng card đè lên khe PCIe, lâu ngày gãy khe hoặc lỏng tiếp xúc."),
					_o("Cắm khi máy đang bật để kiểm tra luôn.", "Không bao giờ cắm hoặc rút VGA khi máy có điện.")],
				"tip": gtip})
		else:
			s.append({"id": "gpu", "title": "Lắp card đồ họa (VGA)", "install": "gpu", "target": "pcie",
				"why": "VGA lắp gần cuối vì nó to, che khe M.2 và cản tay khi đi dây.",
				"q": "Main có 2 khe PCIe x16 dài giống nhau. Bạn cắm VGA vào khe nào?",
				"opts": [
					_o("Khe PCIe x16 trên cùng (gần CPU nhất). Tháo nắp chắn PCI ở lưng case, ấn đến khi lẫy khóa bật, rồi bắt ốc vào khung case.", "Đúng. Khe trên cùng nối thẳng CPU, chạy đủ 16 làn. Khe dưới thường chỉ chạy x4 qua chipset.", true),
					_o("Khe dưới cùng cho thoáng.", "Khe dưới trông dài như khe trên nhưng thường chỉ có 4 làn PCIe qua chipset, VGA sẽ mất hiệu năng đáng kể."),
					_o("Khe nào cũng như nhau vì đều dài bằng nhau.", "Độ dài khe không phản ánh số làn điện. Xem ký hiệu in trên main (PCIEX16_1) hoặc sách hướng dẫn.")],
				"tip": gtip})
		var watts := roundi(60.0 + cpu.heat + gpu.tdp)   # giống Game.power_load()
		var pct := roundi(watts * 100.0 / psu.real)
		var ptip := "Tổng tải ước tính ~%dW; nguồn %dW sẽ chạy khoảng %d%% công suất khi chơi game nặng." % [watts, psu.watt, pct]
		if gpu.hpwr:
			s.append({"id": "gpupower", "title": "Cắm nguồn cho VGA", "install": "gpupower", "target": "gpupower",
				"why": "%s tiêu thụ khoảng %dW. Khe PCIe chỉ cấp tối đa 75W, phần còn lại lấy từ dây nguồn." % [gpu.name, gpu.tdp],
				"q": "Card dùng đầu nguồn 12V-2x6 (16-pin). Cách cắm an toàn là gì?",
				"opts": [
					_o(("Dùng dây 12V-2x6 nguyên bản của nguồn ATX 3.1" if psu.atx3 else "Dùng cáp chuyển đi kèm card, mỗi đầu 8-pin cắm bằng một sợi cáp PCIe riêng") + ", cắm thẳng và ấn hết cỡ đến khi nghe “tách”, không bẻ cong dây sát đầu cắm.", "Chuẩn. Kiểm tra bằng mắt không còn khe hở giữa đầu cắm và card.", true),
					_o("Cắm khoảng 80% là được, miễn card nhận điện.", "Đầu 12V-2x6 cắm không hết là nguyên nhân chính gây chảy nhựa, cháy đầu cắm. Luôn ấn hết cỡ."),
					_o("Bẻ gập dây ngay sát đầu cắm để đóng được nắp hông.", "Bẻ gập sát đầu cắm làm lệch chân tiếp xúc, tăng nhiệt. Để ít nhất khoảng 3,5cm dây thẳng trước khi uốn.")],
				"tip": ptip})
		elif gpu.pin8 > 0:
			var multi: bool = gpu.pin8 > 1
			s.append({"id": "gpupower", "title": "Cắm nguồn cho VGA", "install": "gpupower", "target": "gpupower",
				"why": "%s tiêu thụ khoảng %dW. Khe PCIe chỉ cấp tối đa 75W, phần còn lại lấy từ dây nguồn." % [gpu.name, gpu.tdp],
				"q": "Card cần %d đầu PCIe 8-pin (6+2). Bạn cắm thế nào?" % gpu.pin8,
				"opts": [
					_o("Mỗi ổ 8-pin trên card dùng một sợi cáp PCIe riêng từ nguồn; ghép khít đầu 6+2 rồi cắm đến khi lẫy khóa." if multi else "Dùng một sợi cáp PCIe 8-pin (6+2) từ nguồn, ghép khít đầu 6+2 rồi cắm đến khi lẫy khóa.", "Đúng. Ghép 6+2 lệch là lỗi hay gặp khiến card không nhận nguồn.", true),
					_o("Dùng một sợi cáp có 2 đầu nối tiếp (daisy-chain) cho cả hai ổ.", "Với card khoảng 300W, dồn dòng qua một sợi cáp làm dây nóng. Card công suất cao nên dùng các sợi riêng.") if multi else _o("Không cần cắm, khe PCIe đủ điện.", "Khe PCIe chỉ cấp 75W. Thiếu dây nguồn, card không hoạt động hoặc báo lỗi thiếu nguồn."),
					_o("Dùng đầu chuyển Molex sang PCIe 8-pin.", "Đầu Molex không chịu được dòng điện của VGA. Nếu nguồn thiếu đầu PCIe, cần đổi nguồn.")],
				"tip": ptip})

	s.append({"id": "front", "title": "Cắm dây front panel, USB & âm thanh", "install": "front", "target": "front",
		"why": "Đây là các dây nối nút nguồn, đèn báo, cổng USB và jack âm thanh mặt trước case với mainboard.",
		"q": "Dây nút nguồn (POWER SW), reset và đèn LED rất nhỏ. Bạn cắm thế nào?",
		"opts": [
			_o("Mở sách hướng dẫn mainboard, xem sơ đồ chân F_PANEL. POWER SW và RESET SW không phân cực; POWER LED và HDD LED phải đúng cực (+/–).", "Đúng. Nhiều main còn in sơ đồ ngay cạnh chân cắm.", true),
			_o("Đoán theo màu dây, màu nào giống thì cắm.", "Màu dây không theo chuẩn chung giữa các hãng case. Cắm sai, nút nguồn không hoạt động và bạn sẽ tưởng máy hỏng."),
			_o("Bỏ qua, máy tự bật khi cắm điện.", "Không có dây POWER SW, bấm nút nguồn sẽ không có tác dụng gì.")],
		"tip": "Cổng USB 3.0 trên case cắm vào chân 19-pin màu xanh; USB-C mặt trước cần chân Type-E trên main. Chân USB 3.0 rất dễ gãy: cắm thẳng, đúng chiều."})

	s.append({"id": "fans", "title": "Quạt case & luồng gió", "install": "fans", "target": "fans",
		"why": ("Case kèm sẵn %d quạt." % cs.fans if cs.fans > 0 else "Case không kèm quạt nên bạn cần lắp thêm.") + " Luồng gió tốt giúp CPU và VGA mát hơn 5–15°C.",
		"q": "Bạn bố trí chiều gió của các quạt case thế nào?",
		"opts": [
			_o("Quạt mặt trước hút gió vào, quạt sau và nóc thổi ra; lượng hút vào nhỉnh hơn thổi ra (áp suất dương) để hạn chế bụi.", "Chuẩn. Khí mát đi từ trước ra sau, khí nóng bốc lên thoát ở nóc.", true),
			_o("Tất cả quạt đều hút vào cho thật nhiều gió.", "Không có đường thoát, khí nóng bị nhốt trong case. Phải có quạt thổi ra ở sau hoặc nóc."),
			_o("Tất cả quạt đều thổi ra.", "Áp suất âm hút bụi vào qua mọi khe hở không có lưới lọc. Máy nhanh bẩn và nóng.")],
		"tip": "Mặt quạt có khung chữ thập và nhãn dán là mặt gió thổi ra. Nhiều quạt in mũi tên chỉ chiều gió ở cạnh khung." + (" Case của bạn hút gió kém: nên thêm quạt hút ở đáy hoặc hông." if cs.airflow == "low" else "")})

	var check_opts: Array
	if has_gpu:
		check_opts = [
			_o("Vào cổng DisplayPort hoặc HDMI trên card đồ họa, sau đó gạt công tắc nguồn sang I.", "Đúng. Hình ảnh ra từ card nào thì cắm vào card đó.", true),
			_o("Vào cổng HDMI ở lưng mainboard.", "Khi có VGA rời, cổng hình trên main thường bị tắt (hoặc không dùng được với CPU không iGPU). Lý do số 1 khiến người mới tưởng máy hỏng."),
			_o("Cắm đâu cũng được, Windows sẽ tự nhận.", "Cắm vào main thì game chạy bằng iGPU (nếu có), không dùng được sức mạnh VGA rời bạn đã mua.")]
	else:
		check_opts = [
			_o("Vào cổng HDMI hoặc DisplayPort ở lưng mainboard (dùng iGPU của CPU), sau đó gạt công tắc nguồn sang I.", "Đúng. Không có VGA rời, hình ảnh xuất từ cổng trên main.", true),
			_o("Vào một cổng USB-C bất kỳ trên main.", "Chỉ cổng USB-C có hỗ trợ DisplayPort Alt Mode mới xuất hình. Xem ký hiệu DP cạnh cổng."),
			_o("Không cần màn hình, máy tự cài Windows.", "Bạn cần màn hình để vào BIOS và cài Windows.")]
	s.append({"id": "check", "title": "Kiểm tra lần cuối trước khi bật", "install": "", "target": "",
		"why": "Kiểm tra kỹ trước khi cấp điện giúp tránh phần lớn các ca “máy không lên”.",
		"q": "Trước khi bấm nút nguồn lần đầu, bạn cắm dây màn hình vào đâu?", "opts": check_opts,
		"tip": "Checklist nhanh: 24-pin, 8-pin CPU" + (", nguồn VGA" if has_gpu else "") + ", quạt CPU_FAN, RAM khóa chặt, không còn ốc rơi trong case, công tắc nguồn ở I."})

	var post_tip := "Trong BIOS nên kiểm tra: CPU và RAM nhận đủ dung lượng, nhiệt độ CPU lúc nghỉ (30–50°C), ổ SSD có trong danh sách Boot."
	if gpu.id == "b580" or gpu.id == "b570":
		post_tip += " Card Intel Arc cần bật Resizable BAR trong BIOS."
	elif has_gpu:
		post_tip += " Nên bật Resizable BAR để VGA có thêm vài phần trăm hiệu năng."
	if cpu.socket == "LGA1700" and cpu.id != "i3-14100f" and cpu.id != "i5-12400f":
		post_tip += " Với Intel thế hệ 13/14, hãy cập nhật BIOS mới nhất để có microcode sửa lỗi điện áp."
	if ram.type == "DDR5":
		s.append({"id": "post", "title": "Khởi động lần đầu (POST) & BIOS", "install": "post", "target": "button",
			"why": "POST (Power-On Self-Test) là lúc mainboard tự kiểm tra CPU, RAM, VGA trước khi hiện hình.",
			"q": "Bấm nút nguồn: quạt quay, đèn debug “DRAM” trên main sáng, nhưng màn hình đen suốt 1–2 phút. Bạn làm gì?",
			"opts": [
				_o("Chờ thêm vài phút: lần đầu khởi động DDR5 cần “memory training”. Khi vào được BIOS, bật XMP/EXPO để RAM chạy đúng bus.", "Đúng. Lần khởi động sau sẽ nhanh bình thường.", true),
				_o("Tắt nguồn ngay rồi tháo RAM ra lắp lại.", "Ngắt điện giữa chừng làm quá trình training bắt đầu lại từ đầu. Chờ ít nhất 3–5 phút trước khi kết luận có lỗi."),
				_o("Mang ra cửa hàng bảo hành ngay.", "Lần đầu khởi động lâu là bình thường với DDR5. Chỉ khi đèn debug đứng yên quá 5–10 phút mới cần kiểm tra lại.")],
			"tip": post_tip})
	else:
		s.append({"id": "post", "title": "Khởi động lần đầu (POST) & BIOS", "install": "post", "target": "button",
			"why": "POST (Power-On Self-Test) là lúc mainboard tự kiểm tra CPU, RAM, VGA trước khi hiện hình.",
			"q": "Máy lên hình, vào được BIOS. RAM bạn mua ghi %d MT/s nhưng BIOS báo thấp hơn. Bạn làm gì?" % ram.speed,
			"opts": [
				_o("Vào BIOS bật hồ sơ XMP (Intel) hoặc DOCP/EXPO (AMD) để RAM chạy đúng %d MT/s, lưu và khởi động lại." % ram.speed, "Đúng. Chỉ một cú click mà lấy lại hiệu năng đã trả tiền.", true),
				_o("Không sao, cứ để mặc định.", "Mặc định RAM chạy bus chuẩn JEDEC (DDR4 thường 2133–2666 MT/s). Bạn đang mất hiệu năng đã trả tiền."),
				_o("RAM bị lỗi, đem đổi.", "Đây là bình thường. Bus ghi trên hộp là bus ép xung sẵn, phải bật XMP/EXPO mới chạy đúng.")],
			"tip": post_tip})

	s.append({"id": "os", "title": "Cài Windows & driver", "install": "", "target": "",
		"why": "Phần cứng chỉ chạy hết sức khi có hệ điều hành và driver đúng.",
		"q": "Sau khi cài Windows từ USB, bạn cài driver thế nào?",
		"opts": [
			_o("Tải driver chipset, LAN, WiFi từ trang của hãng mainboard và driver đồ họa từ trang NVIDIA/AMD/Intel, sau đó chạy Windows Update.", "Chuẩn. Luôn lấy driver từ nguồn chính hãng.", true),
			_o("Dùng phần mềm “tự động cài driver” tải từ trang web lạ.", "Các bộ cài driver trôi nổi thường kèm phần mềm quảng cáo, mã độc hoặc driver sai phiên bản."),
			_o("Dùng đĩa CD driver trong hộp mainboard.", "Driver trong đĩa đã cũ từ ngày sản xuất, và đa số máy mới không có ổ đĩa. Tải bản mới nhất từ trang chủ.")],
		"tip": "Sau khi cài xong: theo dõi nhiệt độ bằng HWiNFO, chạy thử Cinebench hoặc 3DMark 15–30 phút để chắc máy ổn định trước khi dùng thật."})
	return s
