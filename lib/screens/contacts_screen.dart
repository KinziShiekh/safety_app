import 'package:flutter/material.dart';
import 'package:flutter_contacts/contact.dart';
import 'package:get/get.dart';
import 'package:women_saftey_app/constants/app_colors.dart';
import '../controllers/contacts_controller.dart';
import 'add_contact_screen.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final contactsController = Get.put(ContactsController());

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Emergency Contacts',
          style: TextStyle(color: AppColors.primary),
        ),
        backgroundColor: Colors.white,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.contacts, color: AppColors.primary),
            onPressed: () =>
                _showPhoneContactsPicker(context, contactsController),
            tooltip: 'Import from Phone',
          ),
        ],
      ),
      body: Obx(() {
        if (contactsController.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (contactsController.contacts.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.contact_phone, size: 80, color: Colors.grey),
                const SizedBox(height: 20),
                const Text(
                  'No emergency contacts',
                  style: TextStyle(fontSize: 18, color: Colors.grey),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () => Get.to(() => const AddContactScreen()),
                  child: const Text('Add Contact'),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          itemCount: contactsController.contacts.length,
          itemBuilder: (context, index) {
            final contact = contactsController.contacts[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.pink,
                  child: Text(
                    contact.name[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(contact.name),
                subtitle: Text('${contact.relation} • ${contact.phone}'),
                trailing: IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () {
                    Get.defaultDialog(
                      title: 'Delete Contact',
                      middleText:
                          'Are you sure you want to delete this contact?',
                      textConfirm: 'Delete',
                      textCancel: 'Cancel',
                      confirmTextColor: Colors.white,
                      buttonColor: Colors.red,
                      onConfirm: () {
                        contactsController.deleteContact(contact.id);
                        Get.back();
                      },
                    );
                  },
                ),
              ),
            );
          },
        );
      }),
    );
  }

  void _showPhoneContactsPicker(
    BuildContext context,
    ContactsController controller,
  ) {
    final searchQuery = ''.obs;
    final relationController = TextEditingController();
    final selectedContact = Rxn<Contact>();

    controller.loadPhoneContacts().then((_) {
      Get.dialog(
        AlertDialog(
          title: const Text('Select Contact'),
          content: SizedBox(
            width: double.maxFinite,
            height: 450,
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search contacts...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onChanged: (value) {
                    searchQuery.value = value.toLowerCase();
                  },
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: Obx(() {
                    if (controller.isPhoneContactsLoading.value) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (controller.phoneContacts.isEmpty) {
                      return const Center(child: Text('No contacts found'));
                    }

                    final filteredContacts = searchQuery.value.isEmpty
                        ? controller.phoneContacts
                        : controller.phoneContacts.where((contact) {
                            final name =
                                contact.displayName?.toLowerCase() ?? '';
                            final phone = contact.phones?.isNotEmpty == true
                                ? contact.phones!.first.number?.toLowerCase() ??
                                      ''
                                : '';
                            return name.contains(searchQuery.value) ||
                                phone.contains(searchQuery.value);
                          }).toList();

                    if (filteredContacts.isEmpty) {
                      return const Center(child: Text('No matching contacts'));
                    }

                    return ListView.builder(
                      itemCount: filteredContacts.length,
                      itemBuilder: (context, index) {
                        final contact = filteredContacts[index];
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(
                              contact.displayName
                                      ?.substring(0, 1)
                                      .toUpperCase() ??
                                  '?',
                            ),
                          ),
                          title: Text(contact.displayName ?? 'Unknown'),
                          subtitle:
                              contact.phones != null &&
                                  contact.phones!.isNotEmpty
                              ? Text(contact.phones.first.number ?? '')
                              : const Text('No phone number'),
                          onTap: () {
                            selectedContact.value = contact;
                          },
                          selected: selectedContact.value == contact,
                          selectedTileColor: Colors.pink.withOpacity(0.1),
                        );
                      },
                    );
                  }),
                ),
                const SizedBox(height: 10),
                Obx(
                  () => selectedContact.value != null
                      ? TextField(
                          controller: relationController,
                          decoration: const InputDecoration(
                            labelText:
                                'Relation (e.g., Father, Husband, Friend)',
                            prefixIcon: Icon(Icons.family_restroom),
                            border: OutlineInputBorder(),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel'),
            ),
            Obx(
              () => ElevatedButton(
                onPressed: selectedContact.value != null
                    ? () {
                        final relation = relationController.text.trim().isEmpty
                            ? 'Friend'
                            : relationController.text.trim();
                        controller.addPhoneContact(
                          selectedContact.value!,
                          relation: relation,
                        );
                      }
                    : null,
                child: const Text('Add Contact'),
              ),
            ),
          ],
        ),
      );
    });
  }
}
