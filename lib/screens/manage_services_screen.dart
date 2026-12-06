import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../theme.dart';
import '../models/user_session.dart';
import '../widgets/app_drawer.dart';

class ManageServicesScreen extends StatefulWidget {
  const ManageServicesScreen({super.key});

  @override
  State<ManageServicesScreen> createState() => _ManageServicesScreenState();
}

class _ManageServicesScreenState extends State<ManageServicesScreen> {
  List<Map<String, dynamic>> _services = [];
  bool _loading = true;
  bool _showAddForm = false;

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _durationController = TextEditingController(text: '30 min');
  final _imageUrlController = TextEditingController();
  String _selectedCategory = 'other';
  bool _creating = false;

  int? _editingServiceId;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    final user = UserSession.user;
    if (user == null) return;
    if (mounted) setState(() => _loading = true);
    try {
      final result = await ApiService.listServices(
        sellerId: int.tryParse(user['id'].toString()) ?? 0,
      );
      if (mounted && result['success'] == true) {
        setState(() {
          _services = List<Map<String, dynamic>>.from(result['services'] ?? []);
        });
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _saveService() async {
    final name = _nameController.text.trim();
    final description = _descriptionController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0;
    final duration = _durationController.text.trim();
    final imageUrl = _imageUrlController.text.trim();
    final category = _selectedCategory;

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Food name is required')),
      );
      return;
    }

    final user = UserSession.user;
    if (user == null) return;

    setState(() => _creating = true);
    try {
      if (_editingServiceId != null) {
        final result = await ApiService.updateService(
          serviceId: _editingServiceId!,
          name: name,
          description: description,
          price: price,
          duration: duration,
          imageUrl: imageUrl.isEmpty ? null : imageUrl,
          category: category,
        );
        if (mounted && result['success'] == true) {
          _clearForm();
          _loadServices();
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result['message'] ?? 'Update failed')),
          );
        }
      } else {
        final result = await ApiService.createService(
          sellerId: int.tryParse(user['id'].toString()) ?? 0,
          name: name,
          description: description,
          price: price,
          duration: duration,
          imageUrl: imageUrl.isEmpty ? null : imageUrl,
          category: category,
        );
        if (mounted && result['success'] == true) {
          _clearForm();
          _loadServices();
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result['message'] ?? 'Create failed')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _clearForm() {
    _nameController.clear();
    _descriptionController.clear();
    _priceController.clear();
    _durationController.text = '30 min';
    _imageUrlController.clear();
    _selectedCategory = 'other';
    setState(() {
      _showAddForm = false;
      _editingServiceId = null;
    });
  }

  Future<void> _deleteService(int serviceId) async {
    try {
      final result = await ApiService.deleteService(serviceId: serviceId);
      if (mounted && result['success'] == true) {
        _loadServices();
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? 'Delete failed')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _editService(Map<String, dynamic> service) {
    _editingServiceId = service['id'];
    _nameController.text = service['name'] ?? '';
    _descriptionController.text = service['description'] ?? '';
    _priceController.text = service['price']?.toString() ?? '';
    _durationController.text = service['duration'] ?? '30 min';
    _imageUrlController.text = service['image_url'] ?? '';
    _selectedCategory = service['category'] ?? 'other';
    setState(() => _showAddForm = true);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _durationController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Food Menu'),
        backgroundColor: AppColors.black,
        foregroundColor: AppColors.yellow,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
      ),
      drawer: const AppDrawer(),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Add/Edit Food Form
                  if (_showAddForm)
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: Container(
                          color: AppColors.yellow.withValues(alpha: 0.05),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _editingServiceId != null ? 'Edit Food Item' : 'Add New Food Item',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.black),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _nameController,
                                decoration: const InputDecoration(labelText: 'Food Name'),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _descriptionController,
                                decoration: const InputDecoration(labelText: 'Description'),
                                maxLines: 3,
                              ),
                              const SizedBox(height: 12),
                              DropdownButtonFormField<String>(
                                value: _selectedCategory,
                                decoration: const InputDecoration(labelText: 'Category'),
                                items: const [
                                  DropdownMenuItem(value: 'drinks', child: Text('Drinks')),
                                  DropdownMenuItem(value: 'bites', child: Text('Bites')),
                                  DropdownMenuItem(value: 'main_course', child: Text('Main Course')),
                                  DropdownMenuItem(value: 'desserts', child: Text('Desserts')),
                                  DropdownMenuItem(value: 'other', child: Text('Other')),
                                ],
                                onChanged: (val) => setState(() => _selectedCategory = val ?? 'other'),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _priceController,
                                      decoration: const InputDecoration(labelText: 'Price'),
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _durationController,
                                      decoration: const InputDecoration(labelText: 'Duration'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _imageUrlController,
                                decoration: const InputDecoration(labelText: 'Image URL'),
                                keyboardType: TextInputType.url,
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                child: BrandButton(
                                  label: _creating ? 'Saving...' : 'Save Food Item',
                                  loading: _creating,
                                  onPressed: _saveService,
                                  icon: _editingServiceId != null ? Icons.edit_rounded : Icons.add_rounded,
                                ),
                              ),
                              const SizedBox(height: 12),
                              BrandButton(
                                label: 'Cancel',
                                inverted: true,
                                onPressed: _clearForm,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  // Add Food button
                  if (!_showAddForm)
                    SizedBox(
                      width: double.infinity,
                      child: BrandButton(
                        label: 'Add Food Item',
                        icon: Icons.add_business_rounded,
                        onPressed: () => setState(() => _showAddForm = true),
                      ),
                    ),
                  const SizedBox(height: 16),
                  // Food List
                  if (_services.isEmpty)
                    const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.store_rounded, size: 64, color: AppColors.grey),
                          SizedBox(height: 12),
                          Text('No food items yet', style: TextStyle(color: AppColors.grey, fontSize: 16)),
                          Text('Add your first food item', style: TextStyle(color: AppColors.grey, fontSize: 14)),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: List.generate(_services.length, (index) {
                        final service = _services[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 8),
                          child: ListTile(
                            leading: service['image_url'] != null && service['image_url'].toString().isNotEmpty
                                ? CircleAvatar(
                                    backgroundImage: NetworkImage(service['image_url']),
                                    backgroundColor: AppColors.yellow,
                                  )
                                : CircleAvatar(
                                    backgroundColor: AppColors.yellow,
                                    child: const Icon(Icons.store_rounded, color: AppColors.black),
                                  ),
                            title: Text(
                              service['name'] ?? 'Food',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.black),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (service['description'] != null && service['description'].toString().isNotEmpty)
                                  Text(
                                    service['description'],
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13, color: AppColors.grey),
                                  ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.yellow.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        (service['category'] ?? 'other').replaceAll('_', ' ').toUpperCase(),
                                        style: const TextStyle(fontSize: 10, color: AppColors.yellow, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    Text(
                                      'TSh ${service['price'] ?? 0}',
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.yellow),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.yellow.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        service['duration'] ?? '30 min',
                                        style: const TextStyle(fontSize: 11, color: AppColors.black, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_rounded, color: AppColors.yellow),
                                  onPressed: () => _editService(service),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_rounded, color: Colors.red),
                                  onPressed: () => _deleteService(int.tryParse(service['id'].toString()) ?? 0),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                ],
              ),
            ),
    );
  }
}
