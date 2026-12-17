import 'dart:io';

abstract final class InnoInstaller {
  static Future<void> install(File setup) async {
    if (!Platform.isWindows) {
      throw UnsupportedError('仅 Windows 支持 Inno Setup 更新');
    }
    await Process.start(setup.absolute.path, const <String>[
      '/BILIMUSICUPDATE=1',
      '/VERYSILENT',
      '/SUPPRESSMSGBOXES',
      '/SP-',
      '/NORESTART',
      '/NORESTARTAPPLICATIONS',
    ], mode: ProcessStartMode.detached);
  }
}
