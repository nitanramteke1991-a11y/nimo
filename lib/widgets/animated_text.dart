import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter/material.dart';
import 'package:nimo/constant/constants.dart';

class AnimatedText extends StatelessWidget {
  const AnimatedText({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width,
      constraints: const BoxConstraints(minHeight: 50),
      decoration: BoxDecoration(
          color: myPrimaryColor, borderRadius: BorderRadius.circular(5)),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
      child: DefaultTextStyle(
        style: const TextStyle(
          fontSize: 25.0,
          fontWeight: FontWeight.bold,
          color: myYellow,
        ),
        child: Center(
          child: AnimatedTextKit(
            isRepeatingAnimation: true,
            repeatForever: true, // Ensures continuous blinking
            animatedTexts: [
              FadeAnimatedText(
                text,
                fadeInEnd: 0.6,

                duration:
                    const Duration(milliseconds: 2000), // Adjust blink speed
              ),
            ],
          ),
        ),
      ),
    );
  }
}
