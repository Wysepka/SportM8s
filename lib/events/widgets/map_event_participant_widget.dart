import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sportm8s/core/logger/logger_service.dart';
import 'package:sportm8s/core/services/storage_service.dart';
import 'package:sportm8s/events/map_event_widget_container.dart';
import 'package:sportm8s/services/server_sport_service.dart';

class MapEventParticipantWidget extends ConsumerStatefulWidget{

  final String displayName;
  final double profileAvatarRadius;
  final String participantID;
  final int participantIndex;
  final bool creatorView;
  final bool isUserCreator;

  final void Function(MapEventParticipantWidget participantWidget)? deleteParticipantCallback;

  MapEventParticipantWidget(this.displayName , this.profileAvatarRadius , this.participantID , this.participantIndex, this.creatorView, this.isUserCreator, this.deleteParticipantCallback);

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _MapEventParticipantWidget();
  
}

class _MapEventParticipantWidget extends ConsumerState<MapEventParticipantWidget>{

  LoggerService logger = LoggerService();

  @override
  Widget build(BuildContext context) {
    final storageServiceAsync = ref.read(storageServiceInitializerProvider);
    return storageServiceAsync.when(
        data: (storageService){
          return FutureBuilder(
              future: storageService.getOtherUserPictureURL(ref, widget.participantID),
              builder: (context , snapshot){
                if(snapshot.connectionState == ConnectionState.waiting){
                  return Row(
                      children: [
                        CircularProgressIndicator(),
                        _userDisplayNameWidget(widget.participantIndex + 1),
                      ]
                  );
                }
                if(snapshot.hasError || !snapshot.hasData){
                  return Row(
                    children: [
                      CircleAvatar(
                        child: Text("Could not load Avatar for UserID: ${widget.participantID}"),
                        radius: widget.profileAvatarRadius,
                      ),
                      _userDisplayNameWidget(widget.participantIndex + 1),
                    ]
                  );
                }

                return MapEventWidgetContainer(
                  marginHorizontal: 3,
                  marginVertical: 3,
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(
                          left: 5 ,
                          top: 5,
                          right: 0,
                          bottom: 5
                        ),
                        child: CircleAvatar(
                          backgroundImage: NetworkImage(snapshot.data!),
                          radius: widget.profileAvatarRadius,
                        ),
                      ),
                      _userDisplayNameWidget(widget.participantIndex + 1),
                      if(widget.creatorView && !widget.isUserCreator)...{
                        SizedBox(
                          width: 5,
                        ),
                        SizedBox(
                          width: widget.profileAvatarRadius * 2,
                          height: widget.profileAvatarRadius * 2,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.red,
                            ),
                            child: IconButton(
                                onPressed: deleteParticipant,
                                icon: Icon(Icons.person_remove),
                                color: Colors.white,
                            ),
                          ),
                        )
                      },
                    ]
                  ),
                );
              });
        },
        error: (error, stacktrace){
          logger.error("Could not Load Storage Service in ${stacktrace} , | Error: ${error}");
          return Center(
            child: Text("Could not load Storage Service"),
          );
        },
        loading: () {
          return CircularProgressIndicator();
        }
    );
  }

  void deleteParticipant(){
    if(widget.deleteParticipantCallback != null) {
      widget.deleteParticipantCallback!(widget);
    }
  }

  Widget _userDisplayNameWidget(int participantIndex){
    ColorScheme colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Text(
        "$participantIndex. ${widget.displayName}",
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}