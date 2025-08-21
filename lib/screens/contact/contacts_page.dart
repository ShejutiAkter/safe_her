import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

import '../../db/db_services.dart';
import '../../models/contactsm.dart';
import '../../utils/constants.dart';

class ContactsPage extends StatefulWidget {
  const ContactsPage({super.key});

  @override
  State<ContactsPage> createState() => _ContactsPageState();
}

class _ContactsPageState extends State<ContactsPage> {
  List<Contact> contacts = [];
  List<Contact> contactsFiltered = [];
  final DatabaseHelper _databaseHelper = DatabaseHelper();

  TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    askPermissions();
  }

  String flattenPhoneNumber(String phoneStr) {
    return phoneStr.replaceAllMapped(RegExp(r'^(\+)|\D'), (Match m) {
      return m[0] == "+" ? "+" : "";
    });
  }

  filterContact() {
    List<Contact> _contacts = [];
    _contacts.addAll(contacts);
    if (searchController.text.isNotEmpty) {
      _contacts.retainWhere((element) {
        String searchTerm = searchController.text.toLowerCase();
        String searchTermFlatten = flattenPhoneNumber(searchTerm);
        String contactName = element.displayName;
        bool nameMatch = contactName.toLowerCase().contains(searchTerm);
        if (nameMatch) return true;

        if (searchTermFlatten.isEmpty) return false;

        var phoneMatch = element.phones.any((p) {
          String phoneFlatten = flattenPhoneNumber(p.number);
          return phoneFlatten.contains(searchTermFlatten);
        });

        return phoneMatch;
      });
    }

    setState(() {
      contactsFiltered = _contacts;
    });
  }

  Future<void> askPermissions() async {
    bool permissionStatus = await FlutterContacts.requestPermission();
    if (permissionStatus) {
      getAllContacts();
      searchController.addListener(() {
        filterContact();
      });
    } else {
      dialogueBox(context, "Access to the contacts denied by the user");
    }
  }

  getAllContacts() async {
    List<Contact> _contacts = await FlutterContacts.getContacts(
      withProperties: true,
      withThumbnail: true,
    );
    setState(() {
      contacts = _contacts;
    });
  }

  // Method to get initials
  String getInitials(String name) {
    List<String> words = name.split(' ');
    String initials = '';
    for (var word in words) {
      if (word.isNotEmpty) {
        initials += word[0].toUpperCase();
      }
    }
    return initials.isNotEmpty ? initials : '?';
  }

  @override
  Widget build(BuildContext context) {
    bool isSearching = searchController.text.isNotEmpty;
    bool listItemExists = (contactsFiltered.isNotEmpty || contacts.isNotEmpty);

    return Scaffold(
      body:
          contacts.isEmpty
              ? Center(child: CircularProgressIndicator())
              : SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: TextField(
                        autofocus: true,
                        controller: searchController,
                        decoration: InputDecoration(
                          labelText: "Search Contact",
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                    ),
                    listItemExists
                        ? Expanded(
                          child: ListView.builder(
                            itemCount:
                                isSearching
                                    ? contactsFiltered.length
                                    : contacts.length,
                            itemBuilder: (BuildContext context, int index) {
                              Contact contact =
                                  isSearching
                                      ? contactsFiltered[index]
                                      : contacts[index];
                              final avatar = contact.thumbnail;
                              return ListTile(
                                title: Text(contact.displayName),
                                leading:
                                    (avatar != null && avatar.isNotEmpty)
                                        ? CircleAvatar(
                                          backgroundColor: kColorRed,
                                          backgroundImage: MemoryImage(avatar),
                                        )
                                        : CircleAvatar(
                                          backgroundColor: kColorRed,
                                          child: Text(
                                            getInitials(contact.displayName),
                                          ),
                                        ),
                                onTap: () {
                                  if (contact.phones.isNotEmpty) {
                                    final String phoneNum =
                                        contact.phones.first.number;
                                    final String name = contact.displayName;
                                    _addContact(TContact(phoneNum, name));
                                  } else {
                                    Fluttertoast.showToast(
                                      msg:
                                          "No phone number found for this contact",
                                    );
                                  }
                                },
                              );
                            },
                          ),
                        )
                        : Center(child: Text("No contacts found")),
                  ],
                ),
              ),
    );
  }

  void _addContact(TContact newContact) async {
    int result = await _databaseHelper.insertContact(newContact);
    if (result != 0) {
      Fluttertoast.showToast(msg: "Contact added successfully");
    } else {
      Fluttertoast.showToast(msg: "Failed to add contact");
    }
    Navigator.of(context).pop(true);
  }
}
