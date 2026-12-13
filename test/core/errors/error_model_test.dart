import 'package:flutter_test/flutter_test.dart';
import 'package:skillpilot/core/errors/error_model.dart';

void main() {
  group('ErrorModel Tests', () {
    test('fromJson parses nested error object with code and description', () {
      final json = {
        'statusCode': 400,
        'succeeded': false,
        'error': {
          'code': 'Auth.InvalidCredentials',
          'description': 'Invalid email or password',
        },
      };

      final model = ErrorModel.fromJson(json);

      expect(model.statusCode, 400);
      expect(model.succeeded, false);
      expect(model.errorCode, 'Auth.InvalidCredentials');
      expect(model.errorMessage, 'Invalid email or password');
    });

    test('fromJson parses list of errors and uses first as errorMessage', () {
      final json = {
        'status': 422,
        'errors': ['Email is required', 'Password is too short'],
      };

      final model = ErrorModel.fromJson(json);

      expect(model.statusCode, 422);
      expect(model.errors, ['Email is required', 'Password is too short']);
      expect(model.errorMessage, 'Email is required');
    });

    test('fromJson parses ASP.NET ModelState dictionary errors map', () {
      final json = {
        'status': 400,
        'title': 'One or more validation errors occurred.',
        'errors': {
          'Email': ['Email is invalid'],
          'Password': 'Password is required',
        },
      };

      final model = ErrorModel.fromJson(json);

      expect(model.statusCode, 400);
      expect(model.errors, ['Email is invalid', 'Password: Password is required']);
      expect(model.errorMessage, 'Email is invalid');
    });

    test('fromJson falls back to message, title, then default message', () {
      expect(
        ErrorModel.fromJson({'message': 'Custom error'}).errorMessage,
        'Custom error',
      );
      expect(
        ErrorModel.fromJson({'title': 'Bad Request'}).errorMessage,
        'Bad Request',
      );
      expect(
        ErrorModel.fromJson({}).errorMessage,
        'An unexpected server error occurred',
      );
    });

    test('toJson serializes fields properly', () {
      const model = ErrorModel(
        statusCode: 500,
        succeeded: false,
        errorMessage: 'Internal server error',
        errorCode: 'ERR_500',
        errors: ['Something went wrong'],
        data: {'traceId': 'abc'},
      );

      final json = model.toJson();

      expect(json['statusCode'], 500);
      expect(json['succeeded'], false);
      expect(json['message'], 'Internal server error');
      expect(json['errorCode'], 'ERR_500');
      expect(json['errors'], ['Something went wrong']);
      expect(json['data'], {'traceId': 'abc'});
    });
  });
}
