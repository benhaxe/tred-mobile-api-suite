class GQLErrorModel {
  const GQLErrorModel({this.message, this.code, this.extensions});

  final String? message;
  final String? code;
  final Map<String, dynamic>? extensions;
}
