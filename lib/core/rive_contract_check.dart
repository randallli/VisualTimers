import 'package:rive/rive.dart' as rive;

import 'rive_contract.dart';

abstract interface class RiveContractProbe {
  bool hasNumber(String name);
  bool hasBoolean(String name);
  bool hasTrigger(String name);
}

List<String> missingContractMembers(RiveContractProbe probe) {
  final missing = <String>[];

  if (!probe.hasNumber(kVmPropertyProgress)) {
    missing.add(kVmPropertyProgress);
  }
  if (!probe.hasNumber(kVmPropertyOvertime)) {
    missing.add(kVmPropertyOvertime);
  }
  if (!probe.hasBoolean(kVmPropertyPaused)) {
    missing.add(kVmPropertyPaused);
  }
  if (!probe.hasTrigger(kVmTriggerFinish)) {
    missing.add(kVmTriggerFinish);
  }
  if (!probe.hasTrigger(kVmTriggerReset)) {
    missing.add(kVmTriggerReset);
  }

  return missing;
}

class ViewModelInstanceProbe implements RiveContractProbe {
  ViewModelInstanceProbe(this.vmi);

  final rive.ViewModelInstance vmi;

  @override
  bool hasNumber(String name) {
    return vmi.number(name) != null;
  }

  @override
  bool hasBoolean(String name) {
    return vmi.boolean(name) != null;
  }

  @override
  bool hasTrigger(String name) {
    return vmi.trigger(name) != null;
  }
}
