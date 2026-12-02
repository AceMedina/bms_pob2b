/// Who residents are sent to when the assistant does not know the answer.
const secretaryName =
    String.fromEnvironment('SECRETARY_NAME', defaultValue: 'Barangay Secretary');
const secretaryPhone =
    String.fromEnvironment('SECRETARY_PHONE', defaultValue: '09XX-XXX-XXXX');