from rest_framework import viewsets, status
from rest_framework.response import Response
from .models import Cart
from .serializers import CartSerializer, CartCreateSerializer


class CartViewSet(viewsets.ModelViewSet):
    queryset = Cart.objects.all()
    serializer_class = CartSerializer

    def get_serializer_class(self):
        if self.action == 'create':
            return CartCreateSerializer
        return CartSerializer

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        cart = serializer.save()
        output_serializer = CartSerializer(cart)
        return Response(output_serializer.data, status=status.HTTP_201_CREATED)

    def list(self, request, *args, **kwargs):
        session_id = request.query_params.get('session_id')
        if session_id:
            queryset = self.queryset.filter(session_id=session_id)
        else:
            queryset = self.queryset.all()
        
        serializer = self.get_serializer(queryset, many=True)
        return Response(serializer.data)
