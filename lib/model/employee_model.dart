// lib/model/employee_model.dart

class EmployeeModel {
  final String id;
  final String name;
  final String fatherSpouseName;
  final String designation;
  final String department;
  final String presentGrade;
  final String dateOfBirth;
  final String joinDate;
  final String lastPromotionDate;
  final String appointmentType;
  final String category;
  final String bloodGroup;
  final String gender;
  final String maritalStatus;
  final String employeeId;
  final String basicSalary;
  final String presentPlaceOfPosting;
  final String presentPostingDate;
  final String retirementDate;
  final String mobileNumber;
  final String email;
  final String uanNo;
  final String panNo;
  final String aadhaarNo;
  final String pranNo;
  final String pfNo;
  final String pensionNo;

  // Additional Fields
  final String reportingOfficer;
  final String reportingOfficer1;
  final String reportingOfficerName;
  final String reportingOfficer1Name;
  final String address;
  final String emergencyContact;
  final List<Map<String, dynamic>> nominees;
  final List<Map<String, dynamic>> serviceHistory;
  final List<Map<String, dynamic>> familyMembers;

  // New address & DB fields
  final String permanentAddress;
  final String temporaryAddress;
  final String emergencyAddress;
  final String employeeGroup;
  final String employeeSubgroup;
  final String dopp;
  final String dosl;
  final String qualification;

  // Bank & Payslip Info
  final String bankAcc;
  final String bankKey;
  final String payscale;
  final String fb;

  const EmployeeModel({
    required this.id,
    required this.name,
    required this.fatherSpouseName,
    required this.designation,
    required this.department,
    required this.presentGrade,
    required this.dateOfBirth,
    required this.joinDate,
    required this.lastPromotionDate,
    required this.appointmentType,
    required this.category,
    required this.bloodGroup,
    required this.gender,
    required this.maritalStatus,
    required this.employeeId,
    required this.basicSalary,
    required this.presentPlaceOfPosting,
    required this.presentPostingDate,
    required this.retirementDate,
    required this.mobileNumber,
    required this.email,
    required this.uanNo,
    required this.panNo,
    required this.aadhaarNo,
    required this.pranNo,
    required this.pfNo,
    required this.pensionNo,
    required this.reportingOfficer,
    required this.reportingOfficer1,
    this.reportingOfficerName = '',
    this.reportingOfficer1Name = '',
    required this.address,
    required this.emergencyContact,
    required this.nominees,
    required this.serviceHistory,
    this.familyMembers = const [],
    this.bankAcc = 'N/A',
    this.bankKey = 'N/A',
    this.payscale = 'N/A',
    this.fb = 'N/A',
    this.permanentAddress = 'N/A',
    this.temporaryAddress = 'N/A',
    this.emergencyAddress = 'N/A',
    this.employeeGroup = 'N/A',
    this.employeeSubgroup = 'N/A',
    this.dopp = 'N/A',
    this.dosl = 'N/A',
    this.qualification = 'N/A',
  });

  static EmployeeModel fromJson(Map<String, dynamic> json) {
    return EmployeeModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      fatherSpouseName: json['fatherSpouseName']?.toString() ?? 'N/A',
      designation: json['designation']?.toString() ?? '',
      department: json['department']?.toString() ?? '',
      presentGrade: json['presentGrade']?.toString() ?? json['employee_subgroup_text']?.toString() ?? '',
      dateOfBirth: json['dateOfBirth']?.toString() ?? '',
      joinDate: json['joinDate']?.toString() ?? '',
      lastPromotionDate: json['lastPromotionDate']?.toString() ?? json['dosl']?.toString() ?? '',
      appointmentType: json['appointmentType']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      bloodGroup: json['bloodGroup']?.toString() ?? '',
      gender: json['gender']?.toString() ?? '',
      maritalStatus: json['maritalStatus']?.toString() ?? json['marital_status']?.toString() ?? json['marital']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? json['employee_number']?.toString() ?? json['id']?.toString() ?? '',
      basicSalary: json['basicSalary']?.toString() ?? json['basicPay']?.toString() ?? json['basic']?.toString() ?? json['basic_salary']?.toString() ?? json['basic_pay']?.toString() ?? '0.00',
      presentPlaceOfPosting: json['presentPlaceOfPosting']?.toString() ?? '',
      presentPostingDate: json['presentPostingDate']?.toString() ?? '',
      retirementDate: json['retirementDate']?.toString() ?? '',
      mobileNumber: json['mobileNumber']?.toString() ?? json['mobile']?.toString() ?? '',
      email: (json['email'] != null && json['email'].toString().trim().isNotEmpty) ? json['email'].toString().trim() : (json['email_id']?.toString() ?? 'N/A'),
      uanNo: (json['uanNo'] != null && json['uanNo'].toString().trim().isNotEmpty) ? json['uanNo'].toString().trim() : (json['uan']?.toString() ?? 'N/A'),
      panNo: json['panNo']?.toString() ?? json['pan_number']?.toString() ?? '',
      aadhaarNo: json['aadhaarNo']?.toString() ?? json['aadhar_number']?.toString() ?? 'N/A',
      pranNo: json['pranNo']?.toString() ?? json['praan_no']?.toString() ?? 'N/A',
      pfNo: json['pfNo']?.toString() ?? json['employee_pf_number']?.toString() ?? 'N/A',
      pensionNo: json['pensionNo']?.toString() ?? json['employee_pension_number']?.toString() ?? 'N/A',
      reportingOfficer: json['reportingOfficer']?.toString() ?? json['reporting_officer']?.toString() ?? '',
      reportingOfficer1: json['reportingOfficer1']?.toString() ?? json['reporting_officer_1']?.toString() ?? '',
      reportingOfficerName: json['reportingOfficerName']?.toString() ?? json['reporting_officer_name']?.toString() ?? '',
      reportingOfficer1Name: json['reportingOfficer1Name']?.toString() ?? json['reporting_officer_1_name']?.toString() ?? '',
      address: json['address']?.toString() ?? json['permanentAddress']?.toString() ?? json['permanent_address']?.toString() ?? '',
      emergencyContact: json['emergencyContact']?.toString() ?? '',
      nominees: (json['nominees'] as List?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [],
      serviceHistory: (json['serviceHistory'] as List?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [],
      familyMembers: (json['familyMembers'] as List?)?.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [],
      bankAcc: json['bankAcc']?.toString() ?? json['bank_account_number']?.toString() ?? json['bank_account_no']?.toString() ?? json['bank_acc']?.toString() ?? 'N/A',
      bankKey: json['bankKey']?.toString() ?? json['bank_key']?.toString() ?? json['ifsc_code']?.toString() ?? json['bank_name']?.toString() ?? 'N/A',
      payscale: json['payscale']?.toString() ?? json['pay_scale']?.toString() ?? (() {
        if (json['serviceHistory'] is List && (json['serviceHistory'] as List).isNotEmpty) {
          for (var s in (json['serviceHistory'] as List).reversed) {
            if (s is Map && s['payscale'] != null && s['payscale'].toString().trim().isNotEmpty && s['payscale'].toString().trim() != 'N/A') {
              return s['payscale'].toString().trim();
            }
          }
        }
        return 'N/A';
      })(),
      fb: json['fb']?.toString() ?? (() {
        if (json['nominees'] is List) {
          for (var n in (json['nominees'] as List)) {
            if (n is Map) {
              final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
              if (b == 'fb') return n['name']?.toString() ?? 'N/A';
            }
          }
        }
        return 'N/A';
      })(),
      permanentAddress: json['permanentAddress']?.toString() ?? json['permanent_address']?.toString() ?? 'N/A',
      temporaryAddress: json['temporaryAddress']?.toString() ?? json['temporary_address']?.toString() ?? 'N/A',
      emergencyAddress: json['currentAddress']?.toString() ?? json['emergencyAddress']?.toString() ?? json['emergency_address']?.toString() ?? 'N/A',
      employeeGroup: json['employeeGroup']?.toString() ?? json['employee_group']?.toString() ?? 'N/A',
      employeeSubgroup: json['employeeSubgroup']?.toString() ?? json['employee_subgroup']?.toString() ?? 'N/A',
      dopp: json['dopp']?.toString() ?? 'N/A',
      dosl: json['dosl']?.toString() ?? json['lastPromotionDate']?.toString() ?? 'N/A',
      qualification: json['qualification']?.toString() ?? json['qual']?.toString() ?? 'N/A',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'fatherSpouseName': fatherSpouseName,
      'designation': designation,
      'department': department,
      'presentGrade': presentGrade,
      'dateOfBirth': dateOfBirth,
      'joinDate': joinDate,
      'lastPromotionDate': lastPromotionDate,
      'appointmentType': appointmentType,
      'category': category,
      'bloodGroup': bloodGroup,
      'gender': gender,
      'maritalStatus': maritalStatus,
      'employeeId': employeeId,
      'basicSalary': basicSalary,
      'presentPlaceOfPosting': presentPlaceOfPosting,
      'presentPostingDate': presentPostingDate,
      'retirementDate': retirementDate,
      'mobileNumber': mobileNumber,
      'email': email,
      'uanNo': uanNo,
      'panNo': panNo,
      'aadhaarNo': aadhaarNo,
      'pranNo': pranNo,
      'pfNo': pfNo,
      'pensionNo': pensionNo,
      'reportingOfficer': reportingOfficer,
      'reportingOfficer1': reportingOfficer1,
      'reportingOfficerName': reportingOfficerName,
      'reportingOfficer1Name': reportingOfficer1Name,
      'address': address,
      'emergencyContact': emergencyContact,
      'nominees': nominees,
      'serviceHistory': serviceHistory,
      'familyMembers': familyMembers,
      'bankAcc': bankAcc,
      'bankKey': bankKey,
      'payscale': payscale,
      'fb': fb,
      'permanentAddress': permanentAddress,
      'temporaryAddress': temporaryAddress,
      'emergencyAddress': emergencyAddress,
      'employeeGroup': employeeGroup,
      'employeeSubgroup': employeeSubgroup,
      'dopp': dopp,
      'dosl': dosl,
    };
  }

  Map<String, dynamic> toRawMap() {
    return {
      'empNo': employeeId,
      'name': name,
      'position': designation,
      'dept': department,
      'subgroupText': presentGrade,
      'dob': dateOfBirth,
      'qual': qualification,
      'apptDate': joinDate,
      'latPromo': (dosl != 'N/A' && dosl.isNotEmpty) ? dosl : lastPromotionDate,
      'dosl': (dosl != 'N/A' && dosl.isNotEmpty) ? dosl : lastPromotionDate,
      'group': employeeGroup != 'N/A' ? employeeGroup : appointmentType,
      'subgroup': employeeSubgroup,
      'caste': category,
      'blood': bloodGroup,
      'gender': gender,
      'marital': maritalStatus,
      'basic': basicSalary,
      'basicSalary': basicSalary,
      'basicPay': basicSalary,
      'subarea': presentPlaceOfPosting,
      'actDoj': presentPostingDate,
      'retireDate': retirementDate,
      'mobile': mobileNumber,
      'email': email,
      'uan': uanNo,
      'pan': panNo,
      'aadhar': aadhaarNo,
      'praan': pranNo,
      'pfNo': pfNo,
      'pension': pensionNo,
      'reportingOfficer': reportingOfficer,
      'reportingOfficer1': reportingOfficer1,
      'reportingOfficerName': reportingOfficerName,
      'reportingOfficer1Name': reportingOfficer1Name,
      'permAddress': permanentAddress != 'N/A' ? permanentAddress : address,
      'tempAddress': temporaryAddress,
      'emergAddress': emergencyAddress,
      'dopp': dopp,
      'nominees': nominees,
      'serviceHistory': serviceHistory,
      'familyMembers': familyMembers,
      'bankAcc': bankAcc,
      'bankKey': bankKey,
      'payscale': (payscale != 'N/A' && payscale.isNotEmpty) ? payscale : (() {
        for (var s in serviceHistory.reversed) {
          final ps = (s['payscale'] ?? '').toString().trim();
          if (ps.isNotEmpty && ps != 'N/A') return ps;
        }
        return 'N/A';
      })(),
      'fb': (fb != 'N/A' && fb.isNotEmpty) ? fb : (() {
        for (var n in nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b == 'fb') return n['name']?.toString() ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomGratuity': (() {
        for (var n in nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b.contains('gratuity')) return n['name'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomGratuityRel': (() {
        for (var n in nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b.contains('gratuity')) return n['relation'] ?? n['relationship'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomPf': (() {
        for (var n in nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b == 'pf' || b.contains('provident')) return n['name'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomPfRel': (() {
        for (var n in nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b == 'pf' || b.contains('provident')) return n['relation'] ?? n['relationship'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomPension': (() {
        for (var n in nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b.contains('pension')) return n['name'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'nomPensionRel': (() {
        for (var n in nominees) {
          final b = (n['benefit'] ?? n['benefitType'] ?? '').toString().toLowerCase();
          if (b.contains('pension')) return n['relation'] ?? n['relationship'] ?? 'N/A';
        }
        return 'N/A';
      })(),
      'spouseDob': (() {
        for (var n in nominees) {
          final rel = (n['relation'] ?? n['relationship'] ?? '').toString().trim().toLowerCase();
          final d = (n['dob'] ?? n['dateOfBirth'] ?? '').toString().trim();
          if ((rel == 'wife' || rel == 'spouse' || rel == 'husband') && d.isNotEmpty && d != 'N/A') {
            return d;
          }
        }
        return 'N/A';
      })(),
    };
  }

  EmployeeModel copyWith({
    String? mobileNumber,
    String? address,
    String? emergencyContact,
    String? permanentAddress,
    String? temporaryAddress,
    String? emergencyAddress,
  }) {
    return EmployeeModel(
      id: id,
      name: name,
      fatherSpouseName: fatherSpouseName,
      designation: designation,
      department: department,
      presentGrade: presentGrade,
      dateOfBirth: dateOfBirth,
      joinDate: joinDate,
      lastPromotionDate: lastPromotionDate,
      appointmentType: appointmentType,
      category: category,
      bloodGroup: bloodGroup,
      gender: gender,
      maritalStatus: maritalStatus,
      employeeId: employeeId,
      basicSalary: basicSalary,
      presentPlaceOfPosting: presentPlaceOfPosting,
      presentPostingDate: presentPostingDate,
      retirementDate: retirementDate,
      mobileNumber: mobileNumber ?? this.mobileNumber,
      email: email,
      uanNo: uanNo,
      panNo: panNo,
      aadhaarNo: aadhaarNo,
      pranNo: pranNo,
      pfNo: pfNo,
      pensionNo: pensionNo,
      reportingOfficer: reportingOfficer,
      reportingOfficer1: reportingOfficer1,
      reportingOfficerName: reportingOfficerName,
      reportingOfficer1Name: reportingOfficer1Name,
      address: address ?? this.address,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      nominees: nominees,
      serviceHistory: serviceHistory,
      familyMembers: familyMembers,
      bankAcc: bankAcc,
      bankKey: bankKey,
      payscale: payscale,
      fb: fb,
      permanentAddress: permanentAddress ?? this.permanentAddress,
      temporaryAddress: temporaryAddress ?? this.temporaryAddress,
      emergencyAddress: emergencyAddress ?? this.emergencyAddress,
      employeeGroup: employeeGroup,
      employeeSubgroup: employeeSubgroup,
      dopp: dopp,
    );
  }
}