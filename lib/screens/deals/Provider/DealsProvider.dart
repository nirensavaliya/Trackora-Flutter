import 'package:flutter/material.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/api_service.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/data/models/Deals_Model.dart';
import 'package:trackora/data/models/People_model.dart';
import 'package:trackora/data/models/contact_model.dart';

class DealsProvider extends ChangeNotifier {
  bool isLoading = false;
  bool isListLoading = false;

  String? errorMessage;

  DealsModel? dealsModel;
  UserModel? userModel;
  ContactModel? contactModel;

  String? editingDealId;

  String get token => GetStorageData.readString(GetStorageData.token) ?? '';

  final TextEditingController titleController = TextEditingController();
  final TextEditingController valueController = TextEditingController();
  final TextEditingController notesController = TextEditingController();

  final GlobalKey<FormState> dealFormKey = GlobalKey<FormState>();

  String selectedStage = 'PROSPECTING';
  String? selectedContactId;
  String? selectedAssignedId;

  final List<String> stageList = ['PROSPECTING'];

  // GET DEALS
  Future<void> getDeals() async {
    isListLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final response = await ApiService().getRequest(
        ApiConstants.deals,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      debugPrint('DEALS STATUS = ${response.statusCode}');
      debugPrint('DEALS RESPONSE = ${response.data}');

      if (response.statusCode == 200) {
        dealsModel = DealsModel.fromJson(response.data);
        debugPrint('DEALS COUNT = ${dealsModel?.data.length ?? 0}');
      } else {
        dealsModel = null;
        errorMessage = 'Unable to load deals.';
      }
    } catch (e) {
      debugPrint('DEALS ERROR = $e');
      errorMessage = e.toString();
      dealsModel = null;
    } finally {
      isListLoading = false;
      notifyListeners();
    }
  }

  // GET PEOPLE
  Future<void> getPeople() async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.people,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      debugPrint('PEOPLE STATUS = ${response.statusCode}');
      debugPrint('PEOPLE RESPONSE = ${response.data}');

      if (response.statusCode == 200) {
        userModel = UserModel.fromJson(response.data);
      } else {
        userModel = null;
      }
    } catch (e) {
      debugPrint('PEOPLE ERROR = $e');
      userModel = null;
    } finally {
      notifyListeners();
    }
  }

  // GET CONTACTS
  Future<void> getContact() async {
    try {
      final response = await ApiService().getRequest(
        ApiConstants.contact,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      debugPrint('CONTACT STATUS = ${response.statusCode}');
      debugPrint('CONTACT RESPONSE = ${response.data}');

      if (response.statusCode == 200) {
        contactModel = ContactModel.fromJson(response.data);
      } else {
        contactModel = null;
      }
    } catch (e) {
      debugPrint('CONTACT ERROR = $e');
      contactModel = null;
    } finally {
      notifyListeners();
    }
  }

  // SET STAGE
  void setStage(String? value) {
    if (value == null) return;

    selectedStage = value;
    notifyListeners();
  }

  // SET CONTACT
  void setContact(String? value) {
    selectedContactId = value;
    notifyListeners();
  }

  // SET ASSIGNED USER
  void setAssignedUser(String? value) {
    selectedAssignedId = value;
    notifyListeners();
  }

  // RESET FORM
  void resetDealForm() {
    titleController.clear();
    valueController.clear();
    notesController.clear();

    selectedStage = 'PROSPECTING';
    selectedContactId = null;
    selectedAssignedId = null;
    editingDealId = null;

    errorMessage = null;
    isLoading = false;

    notifyListeners();
  }

  // CREATE DEAL
  Future<bool> createDeal() async {
    final form = dealFormKey.currentState;

    if (form == null) {
      errorMessage = 'Form is not initialized.';
      notifyListeners();
      return false;
    }

    if (!form.validate()) {
      return false;
    }

    if (selectedContactId == null || selectedContactId!.trim().isEmpty) {
      errorMessage = 'Please select a contact.';
      notifyListeners();
      return false;
    }

    if (selectedAssignedId == null || selectedAssignedId!.trim().isEmpty) {
      errorMessage = 'Please select an employee.';
      notifyListeners();
      return false;
    }

    final dealValue = num.tryParse(valueController.text.trim());

    if (dealValue == null) {
      errorMessage = 'Please enter a valid deal value.';
      notifyListeners();
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final Map<String, dynamic> data = {
        'title': titleController.text.trim(),
        'value': dealValue,
        'stage': selectedStage,
        'notes': notesController.text.trim(),
        'contactId': selectedContactId!.trim(),
        'assignedToId': selectedAssignedId!.trim(),
      };

      debugPrint('======================================');
      debugPrint('CREATE DEAL');
      debugPrint('REQUEST DATA = $data');
      debugPrint('======================================');

      final response = await ApiService().postRequest(
        ApiConstants.deals,
        data: data,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('CREATE DEAL STATUS = ${response.statusCode}');
      debugPrint('CREATE DEAL RESPONSE = ${response.data}');

      if (response.statusCode == 201) {
        debugPrint('DEAL CREATED SUCCESSFULLY');

        await getDeals();

        titleController.clear();
        valueController.clear();
        notesController.clear();

        selectedStage = 'PROSPECTING';
        selectedContactId = null;
        selectedAssignedId = null;
        editingDealId = null;

        return true;
      }

      if (response.data is Map) {
        final responseData = Map<String, dynamic>.from(response.data);

        errorMessage =
            responseData['message']?.toString() ?? 'Unable to create deal.';
      } else {
        errorMessage = 'Unable to create deal.';
      }

      return false;
    } catch (e) {
      debugPrint('CREATE DEAL EXCEPTION = $e');
      errorMessage = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // EDIT DEAL - LOAD EXISTING DATA INTO FORM
  void editDeal(DealData deal) {
    editingDealId = deal.id;

    titleController.text = deal.title;
    valueController.text = deal.value.toString();
    notesController.text = deal.notes ?? '';

    selectedStage = deal.stage;
    selectedContactId = deal.contactId;
    selectedAssignedId = deal.assignedToId;

    errorMessage = null;

    notifyListeners();
  }

  // UPDATE DEAL
  Future<bool> updateDeal(String dealId) async {
    final form = dealFormKey.currentState;

    if (form == null) {
      errorMessage = 'Form is not initialized.';
      notifyListeners();
      return false;
    }

    if (!form.validate()) {
      return false;
    }

    if (selectedContactId == null || selectedContactId!.trim().isEmpty) {
      errorMessage = 'Please select a contact.';
      notifyListeners();
      return false;
    }

    if (selectedAssignedId == null || selectedAssignedId!.trim().isEmpty) {
      errorMessage = 'Please select an employee.';
      notifyListeners();
      return false;
    }

    final dealValue = num.tryParse(valueController.text.trim());

    if (dealValue == null) {
      errorMessage = 'Please enter a valid deal value.';
      notifyListeners();
      return false;
    }

    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final Map<String, dynamic> data = {
        'title': titleController.text.trim(),
        'value': dealValue,
        'stage': selectedStage,
        'notes': notesController.text.trim(),
        'contactId': selectedContactId!.trim(),
        'assignedToId': selectedAssignedId!.trim(),
      };

      debugPrint('======================================');
      debugPrint('UPDATE DEAL');
      debugPrint('DEAL ID = $dealId');
      debugPrint('UPDATE DATA = $data');
      debugPrint('======================================');

      final response = await ApiService().patchRequest(
        '${ApiConstants.deals}/$dealId',
        data: data,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('UPDATE DEAL STATUS = ${response.statusCode}');
      debugPrint('UPDATE DEAL RESPONSE = ${response.data}');

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 204) {
        debugPrint('DEAL UPDATED SUCCESSFULLY');

        await getDeals();
        resetDealForm();

        return true;
      }

      if (response.data is Map) {
        final responseData = Map<String, dynamic>.from(response.data);

        errorMessage =
            responseData['message']?.toString() ?? 'Unable to update deal.';
      } else {
        errorMessage = 'Unable to update deal.';
      }

      return false;
    } catch (e) {
      debugPrint('UPDATE DEAL ERROR = $e');
      errorMessage = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // DELETE DEAL
  Future<bool> deleteDeal(String dealId) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      debugPrint('======================================');
      debugPrint('DELETE DEAL');
      debugPrint('DEAL ID = $dealId');
      debugPrint('======================================');

      final response = await ApiService().deleteRequest(
        '${ApiConstants.deals}/$dealId',
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
      );

      debugPrint('DELETE DEAL STATUS = ${response.statusCode}');
      debugPrint('DELETE DEAL RESPONSE = ${response.data}');

      if (response.statusCode == 200 ||
          response.statusCode == 202 ||
          response.statusCode == 204) {
        debugPrint('DEAL DELETED SUCCESSFULLY');

        await getDeals();
        return true;
      }

      if (response.data is Map) {
        final responseData = Map<String, dynamic>.from(response.data);

        errorMessage =
            responseData['message']?.toString() ?? 'Unable to delete deal.';
      } else {
        errorMessage = 'Unable to delete deal.';
      }

      return false;
    } catch (e) {
      debugPrint('DELETE DEAL ERROR = $e');
      errorMessage = e.toString();
      return false;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    valueController.dispose();
    notesController.dispose();
    super.dispose();
  }
}
