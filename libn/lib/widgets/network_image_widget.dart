import 'package:flutter/material.dart';

/// ✅ Widget réutilisable pour afficher des images depuis URL
/// Remplace tous les Image.memory(base64Decode(...))
class NetworkImageWidget extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final Color? placeholderColor;
  final Color? iconColor;
  final double iconSize;
  final bool showLoadingIndicator;

  const NetworkImageWidget({
    Key? key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
    this.placeholderColor,
    this.iconColor,
    this.iconSize = 32,
    this.showLoadingIndicator = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // ✅ Vérifier si l'URL est valide
    if (imageUrl == null || imageUrl!.isEmpty || !_isValidUrl(imageUrl!)) {
      return _buildPlaceholder();
    }

    Widget image = Image.network(
      imageUrl!,
      fit: fit,
      width: width,
      height: height,
      // ✅ Indicateur de chargement
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) {
          return child;
        }

        if (!showLoadingIndicator) {
          return _buildPlaceholder();
        }

        return Center(
          child: CircularProgressIndicator(
            color: const Color(0xFF1E88E5),
            strokeWidth: 2,
            value: loadingProgress.expectedTotalBytes != null
                ? loadingProgress.cumulativeBytesLoaded /
                    loadingProgress.expectedTotalBytes!
                : null,
          ),
        );
      },
      // ✅ Gestion des erreurs
      errorBuilder: (context, error, stackTrace) {
        print('❌ Error loading image from $imageUrl: $error');
        return _buildPlaceholder();
      },
    );

    // ✅ Appliquer border radius si fourni
    if (borderRadius != null) {
      image = ClipRRect(
        borderRadius: borderRadius!,
        child: image,
      );
    }

    return image;
  }

  /// ✅ Widget de remplacement quand l'image ne peut pas être chargée
  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: placeholderColor ?? Colors.grey[200],
        borderRadius: borderRadius,
      ),
      child: Center(
        child: Icon(
          Icons.image_not_supported,
          color: iconColor ?? Colors.grey[400],
          size: iconSize,
        ),
      ),
    );
  }

  /// ✅ Vérifier si l'URL est valide
  bool _isValidUrl(String url) {
    return url.startsWith('http://') || url.startsWith('https://');
  }
}

/// ✅ Variante avec cache (optionnel - nécessite cached_network_image package)
/// Décommentez si vous ajoutez le package: cached_network_image: ^3.3.0
/*
import 'package:cached_network_image/cached_network_image.dart';

class CachedNetworkImageWidget extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;

  const CachedNetworkImageWidget({
    Key? key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.borderRadius,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (imageUrl == null || imageUrl!.isEmpty) {
      return _buildPlaceholder();
    }

    Widget image = CachedNetworkImage(
      imageUrl: imageUrl!,
      fit: fit,
      width: width,
      height: height,
      placeholder: (context, url) => Center(
        child: CircularProgressIndicator(
          color: Color(0xFF1E88E5),
        ),
      ),
      errorWidget: (context, url, error) => _buildPlaceholder(),
    );

    if (borderRadius != null) {
      image = ClipRRect(
        borderRadius: borderRadius!,
        child: image,
      );
    }

    return image;
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey[200],
      child: Icon(
        Icons.image_not_supported,
        color: Colors.grey[400],
        size: 32,
      ),
    );
  }
}
*/