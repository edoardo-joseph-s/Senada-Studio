import '../admin_state.dart';

// shortcut: akun, kata sandi, dan kode ini ikut terkirim ke browser, jadi cuma
// aman selama isinya data contoh. Ganti dengan Firebase Auth dan backend
// sebelum panel memakai data asli.
const temporaryPassword = 'SenadaPanel2026';
const temporaryCode = '482913';

const panelAccounts = [
  PanelAccount('Ayu Lestari', 'ayu@senada.example', PanelRole.admin),
  PanelAccount('Reza Maulana', 'reza@senada.example', PanelRole.finance),
  PanelAccount('Tika Rahma', 'tika@senada.example', PanelRole.support),
  PanelAccount('Galih Saputro', 'galih@senada.example', PanelRole.partner),
  PanelAccount('Bagas Wirawan', 'bagas@email.example', PanelRole.owner),
  PanelAccount('Sekar Wulandari', 'sekar@email.example', PanelRole.manager),
  PanelAccount('Rani Puspita', 'rani@email.example', PanelRole.reception),
  PanelAccount('Doni Saputra', 'doni@email.example', PanelRole.operator),
  // Calon mitra, pengajuan studionya masih diperiksa.
  PanelAccount('Tono Wibowo', 'tono@email.example', PanelRole.owner),
];

/// Akun aplikasi penyewa, tidak boleh masuk ke panel.
const renterEmails = {'raka@email.example'};

/// Undangan yang belum diterima.
const teamInvite = PanelInvite(
  PanelAccount('Wulan Sari', 'wulan@senada.example', PanelRole.support),
  from: 'Ayu Lestari',
  place: 'Tim Senada',
);
const studioInvite = PanelInvite(
  PanelAccount('Rani Puspita', 'rani@email.example', PanelRole.reception),
  from: 'Bagas Wirawan',
  place: 'Akustika Space',
);
