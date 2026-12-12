/// Bahasa Melayu for the Supplier app (ADR 0010). Keys are the English text in the code.
/// Draft for review by a native speaker. Missing keys fall back to English. Malay has no plural endings, so
/// placeholders that only add an English "s" are left out of the Malay text.
const Map<String, String> msSupplier = {
  // Welcome and sign-in
  'NAKservis! Partner': 'Rakan NAKservis!',
  'Get jobs from customers near you.': 'Dapatkan kerja daripada pelanggan berhampiran anda.',
  'For aircond, plumbing, electrical, cleaning, renovation and pest control businesses.':
      'Untuk perniagaan penghawa dingin, paip, elektrik, pembersihan, pengubahsuaian dan kawalan perosak.',
  'Sign up with your phone': 'Daftar dengan telefon anda',
  'A 6-digit SMS code, no password.': 'Kod SMS 6 digit, tanpa kata laluan.',
  'Set up your business': 'Sediakan perniagaan anda',
  'Your details, the services you offer and your working hours.':
      'Butiran anda, perkhidmatan yang anda tawarkan dan waktu bekerja anda.',
  'Get verified': 'Dapatkan pengesahan',
  'Our team checks your profile before you can take jobs.':
      'Pasukan kami menyemak profil anda sebelum anda boleh menerima kerja.',
  'Get started': 'Mula',
  'Partner sign in': 'Log masuk rakan',
  "We'll send a 6-digit code by SMS. New partner? Your account is created when you verify. Use a different number from your customer account.":
      'Kami akan menghantar kod 6 digit melalui SMS. Rakan baharu? Akaun anda dibuat apabila anda mengesahkannya. '
      'Gunakan nombor yang berbeza daripada akaun pelanggan anda.',
  "Can't reach NAKservis. Check your internet connection.":
      'Tidak dapat menghubungi NAKservis. Semak sambungan internet anda.',
  // Dashboard
  'Menu': 'Menu',
  'Sign out': 'Log keluar',
  'Cancel': 'Batal',
  'Back': 'Kembali',
  'Could not load your profile.': 'Profil anda tidak dapat dimuatkan.',
  'Not yet submitted': 'Belum dihantar',
  'Under review': 'Sedang disemak',
  'Verified partner': 'Rakan yang disahkan',
  'Not approved': 'Tidak diluluskan',
  'Suspended': 'Digantung',
  'Complete the steps below, then submit your profile. Our team verifies every partner before they can take jobs.':
      'Lengkapkan langkah di bawah, kemudian hantar profil anda. Pasukan kami mengesahkan setiap rakan sebelum mereka '
      'boleh menerima kerja.',
  "Submitted{0}. We'll let you know once our team has reviewed your profile. You can still update your services and hours.":
      'Dihantar{0}. Kami akan memaklumkan anda sebaik sahaja pasukan kami menyemak profil anda. Anda masih boleh '
      'mengemas kini perkhidmatan dan waktu anda.',
  'Your profile is verified. Bookings in your areas appear below as invitations. Open the app regularly: each invitation expires after 2 hours.':
      'Profil anda telah disahkan. Tempahan di kawasan anda dipaparkan di bawah sebagai jemputan. Buka aplikasi '
      'dengan kerap: setiap jemputan tamat selepas 2 jam.',
  'Reason: {0}\n\n': 'Sebab: {0}\n\n',
  '{0}Update your details and submit again.': '{0}Kemas kini butiran anda dan hantar semula.',
  'Your partner profile is suspended. Please contact NAKservis support.':
      'Profil rakan anda telah digantung. Sila hubungi sokongan NAKservis.',
  'Rated {0} out of 5 from {1} reviews': 'Dinilai {0} daripada 5 berdasarkan {1} ulasan',
  '{0} · {1} review{2}': '{0} · {1} ulasan',
  'Add your bank account': 'Tambah akaun bank anda',
  "Customers pay in the app by FPX or Touch 'n Go. NAKservis! transfers your earnings to this account. It is needed to submit your profile.":
      "Pelanggan membayar dalam aplikasi melalui FPX atau Touch 'n Go. NAKservis! memindahkan pendapatan anda ke akaun "
      'ini. Ia diperlukan untuk menghantar profil anda.',
  'Add bank account': 'Tambah akaun bank',
  'Add your team size': 'Tambah saiz pasukan anda',
  'Tell us how many workers you have for jobs.': 'Beritahu kami berapa ramai pekerja anda untuk kerja.',
  'Choose the areas you cover below, or you will not receive any bookings.':
      'Pilih kawasan yang anda liputi di bawah, atau anda tidak akan menerima sebarang tempahan.',
  'None of your areas are open for bookings yet. You will get invitations once NAKservis! opens one of them, or add an open area below.':
      'Belum ada kawasan anda yang dibuka untuk tempahan. Anda akan menerima jemputan apabila NAKservis! membuka '
      'salah satunya, atau tambah kawasan yang dibuka di bawah.',
  'New invitations': 'Jemputan baharu',
  'No invitations right now. New bookings in your areas will appear here.':
      'Tiada jemputan buat masa ini. Tempahan baharu di kawasan anda akan dipaparkan di sini.',
  'Your jobs': 'Kerja anda',
  'No open jobs. Accepted bookings appear here until they are done.':
      'Tiada kerja terbuka. Tempahan yang diterima dipaparkan di sini sehingga selesai.',
  'Could not load your jobs.': 'Kerja anda tidak dapat dimuatkan.',
  'Past jobs': 'Kerja lepas',
  'Earnings': 'Pendapatan',
  '{0} left': 'tinggal {0}',
  'Your business': 'Perniagaan anda',
  'Business details': 'Butiran perniagaan',
  'Name, type, contact person and team size': 'Nama, jenis, orang untuk dihubungi dan saiz pasukan',
  '1 worker': '1 pekerja',
  '{0} workers': '{0} pekerja',
  'Services you offer': 'Perkhidmatan yang anda tawarkan',
  'Customers are matched with partners who offer the service they book.':
      'Pelanggan dipadankan dengan rakan yang menawarkan perkhidmatan yang mereka tempah.',
  '{0} service{1} selected': '{0} perkhidmatan dipilih',
  'Areas you cover': 'Kawasan yang anda liputi',
  'Choose where you take jobs': 'Pilih di mana anda menerima kerja',
  '1 area: {1}': '1 kawasan: {1}',
  '{0} areas: {1}': '{0} kawasan: {1}',
  'Bank account for payouts': 'Akaun bank untuk pembayaran',
  'Customers pay in the app; we transfer your earnings here':
      'Pelanggan membayar dalam aplikasi; kami memindahkan pendapatan anda ke sini',
  'Weekly working hours': 'Waktu bekerja mingguan',
  'You are only offered bookings on days you work': 'Anda hanya ditawarkan tempahan pada hari anda bekerja',
  '{0} (optional)': '{0} (pilihan)',
  'Submit for verification': 'Hantar untuk pengesahan',
  'Submit again': 'Hantar semula',
  'Complete your business details, and choose at least one service and one area, to submit.': 'Lengkapkan butiran perniagaan anda, dan pilih sekurang-kurangnya satu perkhidmatan dan satu kawasan, untuk menghantar.',
  'Submit for verification?': 'Hantar untuk pengesahan?',
  'Our team will review your profile. While it is under review, your business name, type and SSM number cannot be changed.':
      'Pasukan kami akan menyemak profil anda. Semasa ia disemak, nama perniagaan, jenis dan nombor SSM anda tidak '
      'boleh ditukar.',
  'Submit': 'Hantar',
  '{0} Missing: {1}.': '{0} Belum lengkap: {1}.',
  'business name': 'nama perniagaan',
  'business type': 'jenis perniagaan',
  'SSM number': 'nombor SSM',
  'contact person': 'orang untuk dihubungi',
  'team size': 'saiz pasukan',
  'services offered': 'perkhidmatan yang ditawarkan',
  'areas covered': 'kawasan diliputi',
  'bank account for payouts': 'akaun bank untuk pembayaran',
  'Not working': 'Tidak bekerja',
  'Other': 'Lain-lain',
  'Booking': 'Tempahan',
  'Job': 'Kerja',
  'Not sent yet': 'Belum dihantar',
  // Business details
  'Business name': 'Nama perniagaan',
  'As customers will see it': 'Seperti yang akan dilihat oleh pelanggan',
  'Enter your business name.': 'Masukkan nama perniagaan anda.',
  'Business type': 'Jenis perniagaan',
  'Individual': 'Individu',
  'Working on your own, with or without an SSM sole-proprietor registration.':
      'Bekerja sendiri, dengan atau tanpa pendaftaran SSM milikan tunggal.',
  'Company': 'Syarikat',
  'Registered with SSM as a company or partnership.': 'Berdaftar dengan SSM sebagai syarikat atau perkongsian.',
  'Choose individual or company.': 'Pilih individu atau syarikat.',
  'SSM registration number': 'Nombor pendaftaran SSM',
  'e.g. 202401012345': 'cth. 202401012345',
  'Enter your SSM registration number.': 'Masukkan nombor pendaftaran SSM anda.',
  'Business name, type and SSM number are locked while your profile is under review or verified. Contact support to change them.':
      'Nama perniagaan, jenis dan nombor SSM dikunci semasa profil anda disemak atau telah disahkan. Hubungi sokongan '
      'untuk menukarnya.',
  'Contact person': 'Orang untuk dihubungi',
  'The person customers and our team will speak to.': 'Orang yang akan dihubungi oleh pelanggan dan pasukan kami.',
  'Enter the contact person.': 'Masukkan orang untuk dihubungi.',
  'Team size (workers)': 'Saiz pasukan (pekerja)',
  'e.g. 3': 'cth. 3',
  'How many people can do jobs, including you. NAKservis! uses this to plan bigger jobs.':
      'Berapa ramai orang yang boleh melakukan kerja, termasuk anda. NAKservis! menggunakannya untuk merancang kerja '
      'yang lebih besar.',
  'Enter a number from 1 to 500.': 'Masukkan nombor dari 1 hingga 500.',
  'Coverage notes (optional)': 'Nota liputan (pilihan)',
  'e.g. No high-rise jobs above 10th floor': 'cth. Tiada kerja bangunan tinggi melebihi tingkat 10',
  'Choose your areas in "Areas you cover". This is just extra detail.':
      'Pilih kawasan anda dalam "Kawasan yang anda liputi". Ini hanya butiran tambahan.',
  'About your business (optional)': 'Tentang perniagaan anda (pilihan)',
  'Experience, certifications, what you are known for': 'Pengalaman, pensijilan, kepakaran anda',
  'Save': 'Simpan',
  'Business details saved': 'Butiran perniagaan disimpan',
  // Services and areas
  'Could not load services.': 'Perkhidmatan tidak dapat dimuatkan.',
  'Choose at least one': 'Pilih sekurang-kurangnya satu',
  'You can offer up to {0} services.': 'Anda boleh menawarkan sehingga {0} perkhidmatan.',
  'Save {0} service{1}': 'Simpan {0} perkhidmatan',
  'Services saved': 'Perkhidmatan disimpan',
  'Could not load areas.': 'Kawasan tidak dapat dimuatkan.',
  'Tick the districts you work in. You\'ll be offered bookings in open districts, on days you have working hours. Districts marked "Coming soon" take no bookings yet, but you can choose them now.':
      'Tandakan daerah tempat anda bekerja. Anda akan ditawarkan tempahan di daerah yang dibuka, pada hari anda '
      'mempunyai waktu bekerja. Daerah bertanda "Akan datang" belum menerima tempahan, tetapi anda boleh memilihnya sekarang.',
  'Select all': 'Pilih semua',
  'Select all in {0}': 'Pilih semua di {0}',
  'Clear': 'Kosongkan',
  'Clear {0}': 'Kosongkan {0}',
  '{0} of {1} selected': '{0} daripada {1} dipilih',
  '{0} of {1} selected · {2}': '{0} daripada {1} dipilih · {2}',
  'coming soon': 'akan datang',
  'Save {0} area{1}': 'Simpan {0} kawasan',
  'Areas saved': 'Kawasan disimpan',
  // Working hours
  'Customers can book you in these hours. Leave a day empty if you do not work that day.':
      'Pelanggan boleh menempah anda dalam waktu ini. Biarkan hari kosong jika anda tidak bekerja pada hari itu.',
  'Monday': 'Isnin', 'Tuesday': 'Selasa', 'Wednesday': 'Rabu', 'Thursday': 'Khamis', 'Friday': 'Jumaat',
  'Saturday': 'Sabtu', 'Sunday': 'Ahad',
  'Add hours on {0}': 'Tambah waktu pada {0}',
  'Start time': 'Masa mula',
  'End time': 'Masa tamat',
  'Start time on {0}': 'Masa mula pada {0}',
  'End time on {0}': 'Masa tamat pada {0}',
  'to': 'hingga',
  'Remove {0} to {1} on {2}': 'Buang {0} hingga {1} pada {2}',
  'End time must be after start time.': 'Masa tamat mesti selepas masa mula.',
  'These hours overlap.': 'Waktu ini bertindih.',
  "Copy Monday's hours to Tue–Fri": 'Salin waktu Isnin ke Sel–Jum',
  'That would be more than {0} time ranges.': 'Itu akan melebihi {0} julat masa.',
  'You can add up to {0} time ranges.': 'Anda boleh menambah sehingga {0} julat masa.',
  'Fix the hours marked in red': 'Betulkan waktu yang bertanda merah',
  'Save hours': 'Simpan waktu',
  'Working hours saved': 'Waktu bekerja disimpan',
  // Bank account
  'Bank account': 'Akaun bank',
  "Customers pay for jobs in the app by FPX or Touch 'n Go. After each job, NAKservis! transfers your earnings to this account.":
      "Pelanggan membayar kerja dalam aplikasi melalui FPX atau Touch 'n Go. Selepas setiap kerja, NAKservis! "
      'memindahkan pendapatan anda ke akaun ini.',
  'Current: {0} ····{1}. Enter the full account number again to change it.':
      'Semasa: {0} ····{1}. Masukkan semula nombor akaun penuh untuk menukarnya.',
  'Bank': 'Bank',
  'e.g. the bank name on your statement': 'cth. nama bank pada penyata anda',
  'Enter your bank.': 'Masukkan bank anda.',
  'Account holder name': 'Nama pemegang akaun',
  'As shown by your bank': 'Seperti yang ditunjukkan oleh bank anda',
  'Enter the account holder name.': 'Masukkan nama pemegang akaun.',
  'Account number': 'Nombor akaun',
  'Enter 6 to 20 digits.': 'Masukkan 6 hingga 20 digit.',
  'Save bank account': 'Simpan akaun bank',
  'Bank account saved': 'Akaun bank disimpan',
  // Invitations
  'Booking invitation': 'Jemputan tempahan',
  'This invitation has expired.': 'Jemputan ini telah tamat.',
  'Respond within {0}, or it goes to another supplier.':
      'Balas dalam masa {0}, atau ia akan diberikan kepada penyedia lain.',
  'Service': 'Perkhidmatan',
  'Area': 'Kawasan',
  'Date': 'Tarikh',
  'Customer note': 'Nota pelanggan',
  'The full address and customer contact are shared after you accept.':
      'Alamat penuh dan hubungan pelanggan dikongsi selepas anda menerima.',
  'Your hours that day: {0}.': 'Waktu anda pada hari itu: {0}.',
  'Accept and choose visit time': 'Terima dan pilih masa lawatan',
  'Visit time on {0}': 'Masa lawatan pada {0}',
  'Decline': 'Tolak',
  'Decline this booking?': 'Tolak tempahan ini?',
  "We'll offer it to another supplier.": 'Kami akan menawarkannya kepada penyedia lain.',
  'Reason (optional)': 'Sebab (pilihan)',
  'e.g. Fully booked that day': 'cth. Penuh pada hari itu',
  'Booking declined': 'Tempahan ditolak',
  'Booking accepted. The customer can now see your business name, phone number and visit time.':
      'Tempahan diterima. Pelanggan kini boleh melihat nama perniagaan, nombor telefon dan masa lawatan anda.',
  // Jobs
  'When': 'Bila',
  'Address': 'Alamat',
  'Customer': 'Pelanggan',
  'Quotation': 'Sebut harga',
  'Paid by the customer: you can start': 'Dibayar oleh pelanggan: anda boleh mula',
  'The customer is paying now': 'Pelanggan sedang membayar',
  'Waiting for the customer to pay': 'Menunggu pelanggan membayar',
  'Check the job, then send the customer your price. They pay for it in the app; start work only after it shows as paid.':
      'Periksa kerja, kemudian hantar harga anda kepada pelanggan. Mereka membayarnya dalam aplikasi; mulakan kerja '
      'hanya selepas ia dipaparkan sebagai dibayar.',
  'The customer declined your quotation of {0}{1} You can send a new one, or call them to agree a price.':
      'Pelanggan menolak sebut harga anda sebanyak {0}{1} Anda boleh menghantar yang baharu, atau menelefon mereka '
      'untuk bersetuju dengan harga.',
  'Write quotation': 'Tulis sebut harga',
  'Send a revised quotation': 'Hantar sebut harga yang disemak semula',
  'Start job': 'Mulakan kerja',
  'Start the job now?': 'Mulakan kerja sekarang?',
  'The customer has paid in the app and will see that work has started.':
      'Pelanggan telah membayar dalam aplikasi dan akan melihat bahawa kerja telah bermula.',
  'Mark job as done': 'Tandakan kerja selesai',
  'Is the job done?': 'Adakah kerja sudah selesai?',
  'The customer has already paid {0} in the app. NAKservis! will transfer your earnings to your bank account, and the customer is asked to rate your work.':
      'Pelanggan telah membayar {0} dalam aplikasi. NAKservis! akan memindahkan pendapatan anda ke akaun bank anda, '
      'dan pelanggan diminta menilai kerja anda.',
  'Job is done': 'Kerja selesai',
  'Job done': 'Kerja selesai',
  'This booking was cancelled{0}. Please do not visit.': 'Tempahan ini telah dibatalkan{0}. Sila jangan datang.',
  ' by the customer': ' oleh pelanggan',
  ' by NAKservis': ' oleh NAKservis',
  'The customer paid {0} in the app.': 'Pelanggan membayar {0} dalam aplikasi.',
  'The customer paid {0} in the app. NAKservis! transferred {1} to your bank{2}{3}.':
      'Pelanggan membayar {0} dalam aplikasi. NAKservis! telah memindahkan {1} ke bank anda{2}{3}.',
  'The customer paid {0} in the app. NAKservis! will transfer {1} to your bank{2}{3}.':
      'Pelanggan membayar {0} dalam aplikasi. NAKservis! akan memindahkan {1} ke bank anda{2}{3}.',
  ' (after {0} commission)': ' (selepas komisen {0})',
  ' (ref {0})': ' (ruj. {0})',
  'Customer rated {0} out of 5 stars': 'Pelanggan memberi penilaian {0} daripada 5 bintang',
  'No past jobs yet.': 'Belum ada kerja lepas.',
  'paid to you': 'dibayar kepada anda',
  'to be paid': 'akan dibayar',
  // Quotation form
  'List each part of the work. The customer sees every line and the total.':
      'Senaraikan setiap bahagian kerja. Pelanggan melihat setiap baris dan jumlahnya.',
  'Item {0}': 'Item {0}',
  'Remove item {0}': 'Buang item {0}',
  'Description': 'Penerangan',
  'Describe this item.': 'Terangkan item ini.',
  'Qty': 'Kuantiti',
  'Price each (RM)': 'Harga seunit (RM)',
  'e.g. 120 or 120.50': 'cth. 120 atau 120.50',
  'Add item': 'Tambah item',
  'Note for the customer (optional)': 'Nota untuk pelanggan (pilihan)',
  'Send quotation': 'Hantar sebut harga',
  'Send {0} to the customer?': 'Hantar {0} kepada pelanggan?',
  'The customer pays for it or declines it in their app. You can start the job once it is paid.':
      'Pelanggan membayar atau menolaknya dalam aplikasi mereka. Anda boleh memulakan kerja selepas ia dibayar.',
  'Send': 'Hantar',
  'Quotation sent to the customer': 'Sebut harga dihantar kepada pelanggan',
  'You receive {0} ({1}%) after the job is done': 'Anda menerima {0} ({1}%) selepas kerja selesai',
  // Earnings
  'Paid to your bank': 'Dibayar ke bank anda',
  'To be paid': 'Akan dibayar',
  '{0} so far': '{0} setakat ini',
  'January': 'Januari', 'February': 'Februari', 'March': 'Mac', 'April': 'April', 'May': 'Mei', 'June': 'Jun',
  'July': 'Julai', 'August': 'Ogos', 'September': 'September', 'October': 'Oktober', 'November': 'November',
  'December': 'Disember',
  '1 job': '1 kerja',
  '{0} jobs': '{0} kerja',
  ' · customers paid {0}': ' · pelanggan membayar {0}',
  'You receive {0}% of what each customer pays; {1}% is NAKservis! commission. Payouts reach your bank within 3 working days of the job being done.':
      'Anda menerima {0}% daripada bayaran setiap pelanggan; {1}% ialah komisen NAKservis!. Pembayaran sampai ke bank '
      'anda dalam masa 3 hari bekerja selepas kerja selesai.',
  'Payouts ({0})': 'Pembayaran ({0})',
  'No payouts yet. When you mark a paid job as done, its payout appears here.':
      'Belum ada pembayaran. Apabila anda menandakan kerja yang telah dibayar sebagai selesai, pembayarannya akan '
      'dipaparkan di sini.',
  'Paid{0}{1}': 'Dibayar{0}{1}',
  ' · ref {0}': ' · ruj. {0}',
  'Due by {0}': 'Perlu dibayar sebelum {0}',
  'Customer paid {0} · commission {1}\n{2}': 'Pelanggan membayar {0} · komisen {1}\n{2}',
  // Help
  'How do invitations work?': 'Bagaimanakah jemputan berfungsi?',
  'When a customer books a service in an area you cover, it is offered to one supplier at a time. You have 2 hours to accept (choosing a visit time within your working hours) or decline. After that it goes to another supplier.':
      'Apabila pelanggan menempah perkhidmatan di kawasan yang anda liputi, ia ditawarkan kepada seorang penyedia '
      'pada satu masa. Anda mempunyai 2 jam untuk menerima (memilih masa lawatan dalam waktu bekerja anda) atau '
      'menolak. Selepas itu ia diberikan kepada penyedia lain.',
  'Why am I not getting invitations?': 'Mengapa saya tidak menerima jemputan?',
  'Check that your business is verified, that you cover districts that are open (not "Coming soon"), that you offer the service, and that your working hours include the customer\'s date.':
      'Pastikan perniagaan anda telah disahkan, anda meliputi daerah yang dibuka (bukan "Akan datang"), anda '
      'menawarkan perkhidmatan tersebut, dan waktu bekerja anda merangkumi tarikh pelanggan.',
  'How do I get paid?': 'Bagaimanakah saya dibayar?',
  "Customers pay in the app (FPX or Touch 'n Go) before you start. After you mark the job as done, NAKservis! transfers your {0}% to your bank account within 3 working days. See Earnings for every payout.":
      "Pelanggan membayar dalam aplikasi (FPX atau Touch 'n Go) sebelum anda mula. Selepas anda menandakan kerja "
      'selesai, NAKservis! memindahkan {0}% anda ke akaun bank anda dalam masa 3 hari bekerja. Lihat Pendapatan '
      'untuk setiap pembayaran.',
  'What is the commission?': 'Berapakah komisennya?',
  '{0}% of what the customer pays. You receive {1}%. The quotation screen shows your share.':
      '{0}% daripada bayaran pelanggan. Anda menerima {1}%. Skrin sebut harga menunjukkan bahagian anda.',
  'Can I take cash?': 'Bolehkah saya menerima tunai?',
  'No. All payment is in the app, so both you and the customer are protected. Start work only after the job shows as paid.':
      'Tidak. Semua pembayaran dibuat dalam aplikasi, jadi anda dan pelanggan sama-sama dilindungi. Mulakan kerja hanya '
      'selepas kerja dipaparkan sebagai dibayar.',
  'Can I change my quotation?': 'Bolehkah saya menukar sebut harga saya?',
  'Yes, send a new one any time before the customer pays; it replaces the old one. While the customer is paying it is locked.':
      'Ya, hantar yang baharu pada bila-bila masa sebelum pelanggan membayar; ia menggantikan yang lama. Semasa '
      'pelanggan sedang membayar, ia dikunci.',
  'What if the customer cancels?': 'Bagaimana jika pelanggan membatalkan?',
  'Customers can cancel only before they pay. After payment, only NAKservis! can cancel, and you are told in the app.':
      'Pelanggan boleh membatalkan hanya sebelum mereka membayar. Selepas pembayaran, hanya NAKservis! boleh '
      'membatalkan, dan anda akan dimaklumkan dalam aplikasi.',
};
