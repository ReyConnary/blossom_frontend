// Single source of truth for the API base URL.
//
// 10.0.2.2 is the Android emulator's special alias for the host
// machine's localhost. Swap this constant when testing on a
// physical phone (use your PC's LAN IP, e.g. 192.168.x.x) or when
// later migrating to online hosting.
//
// Change ONLY this value when switching environments.
// const String kApiBaseUrl = 'http://172.10.2.48:8081/api'; //FTI Lt 12-2
// const String kApiBaseUrl = 'http://172.10.2.48:8081/api'; //FTI Lt 12-2
// const String kApiBaseUrl = 'http://192.168.31.81:8081/api'; //Rumah Bawah
// const String kApiBaseUrl = 'http://192.168.100.10:8081/api'; //Rumah Atas
// const String kApiBaseUrl = 'http://localhost:8081/api'; //Laptop local
const String kApiBaseUrl = 'https://blossom-backend.ethiodeploy.app/api'; // Production
// const String kApiBaseUrl = 'http://10.0.2.2:8081/api'; //Emulator
