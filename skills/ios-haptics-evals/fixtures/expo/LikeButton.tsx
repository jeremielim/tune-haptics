import { useState } from 'react';
import { Pressable, Text } from 'react-native';

export function LikeButton() {
  const [isLiked, setIsLiked] = useState(false);

  return (
    <Pressable onPress={() => setIsLiked(!isLiked)}>
      <Text>{isLiked ? '♥' : '♡'}</Text>
    </Pressable>
  );
}
