import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:nimo/constant/constants.dart';

import 'package:timelines/timelines.dart';

class SessionsTimeline extends StatefulWidget {
  const SessionsTimeline(
      {required this.dataList, required this.selectedIndex, Key? key})
      : super(key: key);

  final List dataList;
  final int selectedIndex;

  @override
  State<SessionsTimeline> createState() => _SessionsTimelineState();
}

class _SessionsTimelineState extends State<SessionsTimeline> {
  final ScrollController _controller = ScrollController();
  final ScrollController _timelineController = ScrollController();

  @override
  void initState() {
    _timelineController.addListener(() {
      _controller.jumpTo(_timelineController.offset);
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        SingleChildScrollView(
          controller: _controller,
          physics: const NeverScrollableScrollPhysics(),
          child: Column(
            children: widget.dataList.map((e) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: myListTileTwo(
                    leadingColor: myTranspsarent,
                    leadingWidth: 70,
                    tileColor: myPrimaryColor.withOpacity(0.2),
                    title: e['name'],
                    subtitle: Row(
                      children: [
                        const Icon(
                          Icons.access_time,
                          size: 18,
                          color: myBlack45,
                        ),
                        const SizedBox(
                          width: 10,
                        ),
                        e['time'] != null
                            ? Text(DateFormat(
                                "dd MMM yyyy, hh:mm a",
                              ).format(e['time'].toDate()))
                            : const Text('-------'),
                      ],
                    )),
              );
            }).toList(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(
            left: 20,
          ),
          child: Timeline.builder(
            itemCount: widget.dataList.length,
            // shrinkWrap: true,
            physics: const BouncingScrollPhysics(),
            controller: _timelineController,
            itemBuilder: (ctx, index) {
              return TimelineTile(
                contents: GestureDetector(
                  onTap: () {},
                  child: const Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                      child: SizedBox(
                        height: 85,
                        width: 1,
                      )),
                ),
                node: TimelineNode(
                  indicator: index <= widget.selectedIndex
                      ? const ContainerIndicator(
                          child: Icon(
                            CupertinoIcons.largecircle_fill_circle,
                            color: Colors.blue,
                          ),
                        )
                      : const ContainerIndicator(
                          child: Icon(
                            CupertinoIcons.circle,
                            color: Colors.grey,
                          ),
                        ),
                  startConnector: index > 0
                      ? DashedLineConnector(
                          thickness: 1,
                          dash: 2,
                          gap: 2,
                          space: 3,
                          color: index <= widget.selectedIndex
                              ? null
                              : Colors.grey,
                        )
                      : null,
                  endConnector: index < widget.dataList.length - 1
                      ? DashedLineConnector(
                          thickness: 1,
                          dash: 2,
                          gap: 2,
                          space: 3,
                          color: index <= widget.selectedIndex - 1
                              ? null
                              : Colors.grey,
                        )
                      : null,
                ),
                nodeAlign: TimelineNodeAlign.start,
                direction: Axis.vertical,

                //nodePosition: 1,
              );
            },
          ),
        ),
      ],
    );
  }
}
