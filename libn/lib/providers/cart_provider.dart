import 'package:flutter/material.dart';
import '../models/cart_item_model.dart';

class CartProvider extends ChangeNotifier {
  List<CartItemModel> _cartItems = [];

  // Flag pour éviter les notifications pendant la saisie
  bool _isSilentUpdate = false;

  List<CartItemModel> get cartItems => _cartItems;

  int get itemCount => _cartItems.length;

  // CALCUL CORRIGÉ: Prendre en compte les unités par boîte
  double get totalPrice => _cartItems.fold(0.0, (sum, item) {
    int unitsPerBox = item.unit;
    int numberOfBoxes = item.quantity;
    double pricePerUnit = item.price;
    double itemTotal = unitsPerBox * numberOfBoxes * pricePerUnit;
    return sum + itemTotal;
  });

  void addToCart(CartItemModel item) {
    int existingIndex = _cartItems.indexWhere((cartItem) => cartItem.productId == item.productId);

    if (existingIndex >= 0) {
      _cartItems[existingIndex].quantity += item.quantity;
    } else {
      _cartItems.add(item);
    }
    notifyListeners();
  }

  void removeFromCart(String productId) {
    _cartItems.removeWhere((item) => item.productId == productId);
    notifyListeners();
  }

  // NOUVELLE VERSION: Mise à jour silencieuse de la quantité (sans notification)
  void updateQuantitySilent(String productId, int quantity) {
    int index = _cartItems.indexWhere((item) => item.productId == productId);
    if (index >= 0) {
      if (quantity <= 0) {
        _cartItems.removeAt(index);
        notifyListeners(); // Notifier uniquement pour la suppression
      } else {
        _cartItems[index].quantity = quantity;
        // PAS de notifyListeners() ici pour éviter l'actualisation pendant la saisie
      }
    }
  }

  // Mise à jour avec notification (pour validation finale)
  void updateQuantity(String productId, int quantity) {
    int index = _cartItems.indexWhere((item) => item.productId == productId);
    if (index >= 0) {
      if (quantity <= 0) {
        _cartItems.removeAt(index);
      } else {
        _cartItems[index].quantity = quantity;
      }
      notifyListeners();
    }
  }

  // Mettre à jour toutes les quantités en une seule fois (pour checkout)
  void updateAllQuantities(Map<String, int> quantities) {
    for (var entry in quantities.entries) {
      int index = _cartItems.indexWhere((item) => item.productId == entry.key);
      if (index >= 0) {
        if (entry.value <= 0) {
          _cartItems.removeAt(index);
        } else {
          _cartItems[index].quantity = entry.value;
        }
      }
    }
    notifyListeners();
  }

  void clearCart() {
    _cartItems.clear();
    notifyListeners();
  }

  // NOUVELLES MÉTHODES UTILES

  int get totalUnits => _cartItems.fold(0, (sum, item) {
    int unitsPerBox = item.unit;
    int numberOfBoxes = item.quantity;
    return sum + (unitsPerBox * numberOfBoxes);
  });

  int get totalBoxes => _cartItems.fold(0, (sum, item) => sum + item.quantity);

  bool isInCart(String productId) {
    return _cartItems.any((item) => item.productId == productId);
  }

  int getProductQuantity(String productId) {
    int index = _cartItems.indexWhere((item) => item.productId == productId);
    return index >= 0 ? _cartItems[index].quantity : 0;
  }

  int getProductTotalUnits(String productId) {
    int index = _cartItems.indexWhere((item) => item.productId == productId);
    if (index >= 0) {
      int unitsPerBox = _cartItems[index].unit;
      int numberOfBoxes = _cartItems[index].quantity;
      return unitsPerBox * numberOfBoxes;
    }
    return 0;
  }

  double getProductTotalPrice(String productId) {
    int index = _cartItems.indexWhere((item) => item.productId == productId);
    if (index >= 0) {
      CartItemModel item = _cartItems[index];
      int unitsPerBox = item.unit;
      int numberOfBoxes = item.quantity;
      double pricePerUnit = item.price;
      return unitsPerBox * numberOfBoxes * pricePerUnit;
    }
    return 0.0;
  }

  // Forcer une notification (pour forcer le rebuild quand nécessaire)
  void forceNotify() {
    notifyListeners();
  }
}