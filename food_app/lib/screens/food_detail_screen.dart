import 'package:flutter/material.dart';
import '../models/cart.dart';
import '../models/food.dart';

class FoodDetailScreen extends StatefulWidget {
  final Food food;

  const FoodDetailScreen({super.key, required this.food});

  @override
  State<FoodDetailScreen> createState() => _FoodDetailScreenState();
}

class _FoodDetailScreenState extends State<FoodDetailScreen> {
  final _noteController = TextEditingController();
  final List<FoodOption> _selectedOptions = [];
  double _currentTotalPrice = 0;

  @override
  void initState() {
    super.initState();
    _currentTotalPrice = widget.food.price;
  }

  void _updateTotalPrice() {
    double optionsPrice = _selectedOptions.fold(0, (sum, option) => sum + option.price);
    setState(() {
      _currentTotalPrice = widget.food.price + optionsPrice;
    });
  }
  
  void _addToCart() {
    CartManager().addToCart(
      widget.food,
      selectedOptions: _selectedOptions,
      note: _noteController.text,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Đã thêm vào giỏ hàng!"),
        backgroundColor: Colors.green,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.food.name)),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image Carousel
            if (widget.food.imageUrls.isNotEmpty)
              SizedBox(
                height: 250,
                child: PageView.builder(
                  itemCount: widget.food.imageUrls.length,
                  itemBuilder: (context, index) {
                    return Image.network(widget.food.imageUrls[index], fit: BoxFit.cover, errorBuilder: (c, e, s) => const Icon(Icons.error));
                  },
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.food.name, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text("${widget.food.price.toStringAsFixed(0)}đ", style: Theme.of(context).textTheme.titleLarge?.copyWith(color: Colors.orange, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Text(widget.food.description, style: Theme.of(context).textTheme.bodyLarge),
                  const SizedBox(height: 20),
                  if (widget.food.options.isNotEmpty) _buildOptionsSection(),
                  const SizedBox(height: 20),
                  _buildNoteSection(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _buildAddToCartButton(),
    );
  }

  Widget _buildOptionsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Tùy chọn:", style: Theme.of(context).textTheme.titleMedium),
        ...widget.food.options.map((option) {
          return CheckboxListTile(
            title: Text(option.name),
            subtitle: Text("+${option.price.toStringAsFixed(0)}đ"),
            value: _selectedOptions.contains(option),
            onChanged: (isSelected) {
              setState(() {
                if (isSelected == true) {
                  _selectedOptions.add(option);
                } else {
                  _selectedOptions.remove(option);
                }
                _updateTotalPrice();
              });
            },
          );
        }).toList(),
      ],
    );
  }

  Widget _buildNoteSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Ghi chú:", style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        TextField(
          controller: _noteController,
          decoration: const InputDecoration(
            hintText: 'Ví dụ: không cay, ít hành...',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
      ],
    );
  }

  Widget _buildAddToCartButton() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10)],
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
        onPressed: _addToCart,
        child: Text("Thêm vào giỏ - ${_currentTotalPrice.toStringAsFixed(0)}đ"),
      ),
    );
  }
}
