// Widget personalizado para el catálogo de GenUI: una tarjeta de producto.
//
// Esto NO es código que Gemini genere. Es Dart fijo (escrito por nosotros) que
// se registra en el catálogo. Gemini solo "ordena" este widget emitiendo un
// JSON A2UI con  "component": "ProductCard"  y sus propiedades. El SDK busca
// este CatalogItem por su `name` y ejecuta el `widgetBuilder` de abajo.
//
// Anatomía de un CatalogItem (las 4 piezas):
//   1. name         -> el identificador que Gemini escribe en el JSON.
//   2. dataSchema   -> qué propiedades acepta (va dentro del system prompt).
//   3. widgetBuilder-> cómo se renderiza en Flutter real (esto es Flutter normal).
//   4. exampleData  -> un ejemplo few-shot para que el modelo lo use bien.

import 'package:flutter/material.dart';
import 'package:genui/genui.dart';
import 'package:json_schema_builder/json_schema_builder.dart';

/// Schema de datos: declara las propiedades que el modelo puede (o debe) enviar.
/// Usamos strings literales simples (no referencias al data model) para mantener
/// el ejemplo claro: el modelo escribe los valores directamente en el JSON.
final _schema = S.object(
  description:
      'Una tarjeta de producto para e-commerce: imagen, título, descripción '
      'corta, precio y un botón de acción. Úsala cuando el usuario pida mostrar '
      'productos, artículos de una tienda, o un catálogo. Para varios productos, '
      'crea varias ProductCard dentro de un Column o una List.',
  properties: {
    'title': S.string(description: 'Nombre del producto. Obligatorio.'),
    'subtitle': S.string(
      description: 'Descripción corta o características. Opcional.',
    ),
    'price': S.string(
      description: 'Precio ya formateado para mostrar, ej. "\$19.99". Opcional.',
    ),
    'imageUrl': S.string(
      description: 'URL de red (https://...) de la imagen del producto. Opcional.',
    ),
    'buttonLabel': S.string(
      description: 'Texto del botón. Opcional; por defecto "Agregar al carrito".',
    ),
  },
  required: ['title'],
);

/// Lee una propiedad como String de forma tolerante: acepta un string literal
/// o, por si el modelo lo envuelve, un mapa con `literalString`.
String? _str(Object? v) {
  if (v is String) return v;
  if (v is Map && v['literalString'] is String) {
    return v['literalString'] as String;
  }
  return null;
}

/// El CatalogItem que se registra en el catálogo.
final productCard = CatalogItem(
  name: 'ProductCard',
  dataSchema: _schema,
  widgetBuilder: (itemContext) {
    final data = itemContext.data as JsonMap;
    final title = _str(data['title']) ?? 'Producto';
    final subtitle = _str(data['subtitle']);
    final price = _str(data['price']);
    final imageUrl = _str(data['imageUrl']);
    final buttonLabel = _str(data['buttonLabel']) ?? 'Agregar al carrito';

    final theme = Theme.of(itemContext.buildContext);

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty)
            SizedBox(
              height: 150,
              width: double.infinity,
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) => progress == null
                    ? child
                    : const Center(child: CircularProgressIndicator()),
                errorBuilder: (context, error, stack) => Container(
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: const Center(child: Icon(Icons.image_not_supported)),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (price != null && price.isNotEmpty)
                      Text(
                        price,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    FilledButton.icon(
                      onPressed: () {
                        // Feedback inmediato y autocontenido. En una app real
                        // aquí dispararías itemContext.dispatchEvent(...) para
                        // notificar al backend o continuar la conversación.
                        ScaffoldMessenger.of(itemContext.buildContext)
                          ..clearSnackBars()
                          ..showSnackBar(
                            SnackBar(content: Text('Agregado: $title')),
                          );
                      },
                      icon: const Icon(Icons.add_shopping_cart, size: 18),
                      label: Text(buttonLabel),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  },
  // Ejemplo few-shot: le enseña al modelo el formato exacto. El componente raíz
  // debe tener id "root". Aquí mostramos 2 productos dentro de un Column.
  exampleData: [
    () => '''
      [
        {
          "id": "root",
          "component": "Column",
          "children": ["p1", "p2"]
        },
        {
          "id": "p1",
          "component": "ProductCard",
          "title": "Auriculares inalámbricos",
          "subtitle": "Cancelación de ruido, 30h de batería",
          "price": "\$129.99",
          "imageUrl": "https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=400",
          "buttonLabel": "Agregar al carrito"
        },
        {
          "id": "p2",
          "component": "ProductCard",
          "title": "Mochila urbana",
          "subtitle": "Resistente al agua, compartimento para laptop",
          "price": "\$59.00",
          "imageUrl": "https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=400"
        }
      ]
    ''',
  ],
);
