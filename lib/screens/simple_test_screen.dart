import 'package:flutter/material.dart';

class SimpleTestScreen extends StatefulWidget {
  @override
  _SimpleTestScreenState createState() => _SimpleTestScreenState();
}

class _SimpleTestScreenState extends State<SimpleTestScreen> {
  String _status = 'Not logged in';
  bool _isLoading = false;

  Future<void> _mockRegister() async {
    setState(() {
      _isLoading = true;
    });

    await Future.delayed(Duration(seconds: 2));

    setState(() {
      _status = 'Registered as Test User';
      _isLoading = false;
    });
  }

  Future<void> _mockLogin() async {
    setState(() {
      _isLoading = true;
    });

    await Future.delayed(Duration(seconds: 2));

    setState(() {
      _status = 'Logged in as test@example.com';
      _isLoading = false;
    });
  }

  void _mockLogout() {
    setState(() {
      _status = 'Not logged in';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Simple Auth Test'),
        backgroundColor: Colors.green,
      ),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Auth Test',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 30),
              
              if (_isLoading)
                CircularProgressIndicator(),
              
              if (!_isLoading)
                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.3),
                        blurRadius: 5,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        _status,
                        style: TextStyle(
                          fontSize: 18,
                          color: _status.contains('Not logged in') 
                              ? Colors.grey 
                              : Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 20),
                      
                      if (_status.contains('Not logged in'))
                        Column(
                          children: [
                            ElevatedButton(
                              onPressed: _mockRegister,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                minimumSize: Size(200, 50),
                              ),
                              child: Text('Mock Register'),
                            ),
                            SizedBox(height: 10),
                            ElevatedButton(
                              onPressed: _mockLogin,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                                minimumSize: Size(200, 50),
                              ),
                              child: Text('Mock Login'),
                            ),
                          ],
                        )
                      else
                        ElevatedButton(
                          onPressed: _mockLogout,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            minimumSize: Size(200, 50),
                          ),
                          child: Text('Logout'),
                        ),
                    ],
                  ),
                ),
              
              SizedBox(height: 30),
              Text(
                'This is a mock test without Firebase.\nNext step: Implement real Firebase integration.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}