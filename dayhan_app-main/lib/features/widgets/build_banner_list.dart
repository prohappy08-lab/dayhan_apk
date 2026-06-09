import 'package:flutter/material.dart';

Widget buildBannerList() {
  return SizedBox(
        height: 250,
        width: double.infinity,
        child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 5,
            itemBuilder: (context, index) {
              return Column(
                children: [
                  Container(
                    color: Colors.black12,
                    margin: const EdgeInsets.fromLTRB(5,5,5,0),
                    height: 220,
                    width: 200,
                    child: const Center(
                      child: Icon(Icons.person_2)
                    ),
                  ),
                  Container(height: 20, width: 200, color: Colors.green),
                ],
              );
            }
        ),
  );
}